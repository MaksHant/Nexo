import SwiftUI
import AppKit
import Darwin

/// The internet this Mac takes from the phone over the cable. AirBridge on the phone runs a small SOCKS5 proxy on
/// its own loopback (CableProxy.kt there), adb carries that port over the cable (`adb forward tcp:10808 tcp:10808`),
/// and macOS is told to send its traffic through it. Nothing of the phone's connection is touched: it is an
/// ordinary SOCKS5 proxy, the same thing "Every Proxy" does, only built in.
nonisolated enum CableNet {
    /// The port both ends agree on: the phone's CableProxy.PORT, forwarded to the same number here.
    static let port: UInt16 = 10808
    static let onKey = "AirBridge.cableInternetOn"
    static let statusNote = Notification.Name("AirBridgeCableInternetStatus")

    /// The status of a short command: did it work, and what did it say.
    struct Answer: Sendable {
        let ok: Bool
        let text: String
    }

    /// Runs a short tool (networksetup, route) and waits for it: they all answer at once.
    static func run(_ path: String, _ args: [String]) -> (status: Int32, text: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return (-1, error.localizedDescription) }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Runs `adb <args>` here and now: for the quit path, where nothing can wait.
    static func adbSync(_ args: [String]) {
        guard let bin = Cable.binary else { return }
        ADB.prepareHome()
        var env = ADB.environment(home: ADB.homeDir.path, logPath: Cable.supportDir.appendingPathComponent("adb.log").path)
        env["ANDROID_ADB_SERVER_PORT"] = String(Cable.serverPort)
        env.removeValue(forKey: "ADB_USB")
        env.removeValue(forKey: "ADB_EMU")
        let p = Process()
        p.executableURL = bin
        p.arguments = args
        p.environment = env
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return }
        p.waitUntilExit()
    }

    /// The network service this Mac goes out through right now ("Wi-Fi", "Ethernet"…): the proxy is set on that one.
    static func activeService() -> String? {
        let route = run("/sbin/route", ["-n", "get", "default"]).text
        guard let line = route.split(whereSeparator: \.isNewline).first(where: { $0.contains("interface:") }),
              let device = line.split(separator: ":").last.map({ $0.trimmingCharacters(in: .whitespaces) }),
              !device.isEmpty else { return nil }
        let order = run("/usr/sbin/networksetup", ["-listnetworkserviceorder"]).text
        var name: String?
        for line in order.split(whereSeparator: \.isNewline).map(String.init) {
            if line.hasPrefix("("), let r = line.range(of: ") ") {
                if line.contains("Hardware Port") { continue }
                name = String(line[r.upperBound...])
            } else if line.contains("Device: \(device)") {
                return name
            }
        }
        return nil
    }

    /// Points this Mac's traffic at the forwarded port, or stops doing that.
    static func setProxy(_ service: String, on: Bool) -> Answer {
        if on {
            run("/usr/sbin/networksetup", ["-setsocksfirewallproxy", service, "127.0.0.1", String(port)])
            let r = run("/usr/sbin/networksetup", ["-setsocksfirewallproxystate", service, "on"])
            return Answer(ok: r.status == 0, text: r.text)
        }
        let r = run("/usr/sbin/networksetup", ["-setsocksfirewallproxystate", service, "off"])
        return Answer(ok: r.status == 0, text: r.text)
    }

    /// The greeting only: does the phone's proxy answer on the forwarded port? Nothing is sent to the internet, so
    /// this is safe to ask every few seconds.
    static func socksAlive() -> Bool {
        let fd = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = port.bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let connected = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        } == 0
        guard connected else { return false }
        let hello: [UInt8] = [0x05, 0x01, 0x00]      // SOCKS5, one method: no authentication
        guard write(fd, hello, 3) == 3 else { return false }
        var p = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        guard poll(&p, 1, 1200) > 0 else { return false }
        var answer = [UInt8](repeating: 0, count: 2)
        guard read(fd, &answer, 2) == 2 else { return false }
        return answer[0] == 0x05 && answer[1] == 0x00
    }
}

/// The switch in Settings › General. While it is on: the port is forwarded over the cable, macOS is told to use the
/// proxy, and both are taken back the moment the phone stops answering or the app quits - a Mac left with a proxy
/// that leads nowhere has no internet at all.
@MainActor
final class CableInternet {
    static let shared = CableInternet()

    private var timer: Timer?
    private var busy = false
    /// What we turned on, so it can be turned off again: the adb pipe and the service whose proxy we set.
    private var pipe: (serial: String, port: UInt16)?
    private var service: String?
    private(set) var statusText = ""

    private init() {
        // Quitting must not leave the Mac pointing at a proxy that died with the app.
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification,
                                               object: nil, queue: nil) { _ in
            MainActor.assumeIsolated { CableInternet.shared.offNow() }
        }
    }

    var isOn: Bool { UserDefaults.standard.bool(forKey: CableNet.onKey) }

    /// Called when the app starts: the switch is remembered, the pipe is not.
    func resumeIfOn() {
        guard isOn, timer == nil else { return }
        start()
    }

    func setOn(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: CableNet.onKey)
        if on { start() } else { stop() }
    }

    func start() {
        guard isOn else { return }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
            Task { @MainActor in await CableInternet.shared.tick() }
        }
        Task { await tick() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        offNow()
    }

    private func tick() async {
        guard isOn, !busy else { return }
        busy = true
        defer { busy = false }

        // Already working: the proxy is set and the phone answers.
        if service != nil, await CableNet.detached({ CableNet.socksAlive() }) { return }

        await off()
        guard Cable.binary != nil else { return }   // adb travels with the app, so this cannot really happen
        let list = await Cable.run(["devices"], timeout: 20)
        guard let serial = Cable.parseDevices(list.text).ready.first else {
            setStatus(tr("No phone on the cable"))
            return
        }
        _ = await Cable.run(Cable.forward(serial, local: CableNet.port, remote: CableNet.port), timeout: 8)
        pipe = (serial, CableNet.port)
        // The phone needs a moment to answer through the fresh pipe.
        var alive = false
        for _ in 0..<5 {
            if await CableNet.detached({ CableNet.socksAlive() }) { alive = true; break }
            try? await Task.sleep(nanoseconds: 400_000_000)
        }
        guard alive else {
            await off()
            setStatus(tr("The phone did not answer: open AirBridge on it"))
            return
        }
        guard let svc = await CableNet.detached({ CableNet.activeService() }) else {
            await off()
            setStatus(tr("Could not turn the proxy on: {0}", "no network service"))
            return
        }
        let res = await CableNet.detached { CableNet.setProxy(svc, on: true) }
        guard res.ok else {
            await off()
            setStatus(tr("Could not turn the proxy on: {0}", res.text))
            return
        }
        service = svc
        setStatus(tr("The Mac is online through the phone"))
    }

    /// Turns the proxy off and takes the pipe down: the Mac goes back to its own internet.
    private func off() async {
        turnProxyOff()
        if let p = pipe {
            pipe = nil
            _ = await Cable.run(Cable.removeForward(p.serial, local: p.port), timeout: 5)
        }
    }

    /// The same without waiting: used when the app quits, where nobody can wait for anything.
    private func offNow() {
        timer?.invalidate()
        timer = nil
        turnProxyOff()
        if let p = pipe {
            pipe = nil
            CableNet.adbSync(Cable.removeForward(p.serial, local: p.port))
        }
        setStatus(nil)
    }

    private func turnProxyOff() {
        guard let svc = service else { return }
        service = nil
        CableNet.setProxy(svc, on: false)
    }

    private func setStatus(_ text: String?) {
        statusText = text ?? ""
        NotificationCenter.default.post(name: CableNet.statusNote, object: nil, userInfo: ["text": text ?? ""])
    }
}

extension CableNet {
    /// Keeps the settings window responsive while a tool runs (networksetup and a socket probe both take a moment).
    static func detached<T: Sendable>(_ body: @escaping @Sendable () -> T) async -> T {
        await Task.detached(priority: .utility, operation: body).value
    }
}

/// Settings › the internet this Mac takes from the phone over the cable.
struct CableInternetSection: View {
    @AppStorage(CableNet.onKey) private var on = false
    @State private var status = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "network", title: tr("Internet over the USB cable"),
                             hint: tr("Your Mac goes online through the phone's connection"), isOn: $on)
                .onChange(of: on) { _, v in CableInternet.shared.setOn(v) }
            if !status.isEmpty {
                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { status = CableInternet.shared.statusText }
        .onReceive(NotificationCenter.default.publisher(for: CableNet.statusNote)) { note in
            status = (note.userInfo?["text"] as? String) ?? ""
        }
    }
}

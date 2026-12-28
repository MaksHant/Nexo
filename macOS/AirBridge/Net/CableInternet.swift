import SwiftUI
import AppKit
import Darwin

/// The internet this Mac takes from the phone over the cable. AirBridge on the phone runs a small proxy on its own
/// loopback (CableProxy.kt there), adb carries that port over the cable (`adb forward tcp:47652 tcp:47652`), and
/// macOS is told to send its traffic through it. Nothing of the phone's connection is touched: it is an ordinary
/// HTTP proxy, the same thing "Every Proxy" does, only built in.
///
/// It runs under the cable switch ("Connect over the USB cable") and only when the Mac has no internet of its own:
/// sending a Wi-Fi connection through the phone's mobile data would only burn it.
nonisolated enum CableNet {
    /// The port both ends agree on: the phone's CableProxy.PORT, forwarded to the same number here. Next to the
    /// ports AirBridge already uses (47632…47641) and away from the usual proxy ports (1080, 8080, 10808…), so
    /// another proxy on either side cannot already be sitting on it.
    static let port: UInt16 = 47652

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
        let p = Process()
        p.executableURL = URL(fileURLWithPath: bin.path)
        p.arguments = args
        p.environment = Cable.adbEnvironment()
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return }
        p.waitUntilExit()
    }

    /// The network services macOS knows, in its own order: "Wi-Fi", "Ethernet", "Thunderbolt Bridge"…
    static func services() -> [String] {
        let order = run("/usr/sbin/networksetup", ["-listnetworkserviceorder"]).text
        var list: [String] = []
        for line in order.split(whereSeparator: \.isNewline).map(String.init) {
            guard line.hasPrefix("("), !line.contains("Hardware Port"), let r = line.range(of: ") ") else { continue }
            list.append(String(line[r.upperBound...]))
        }
        return list
    }

    /// The network service this Mac goes out through right now ("Wi-Fi", "Ethernet"…), if any.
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

    /// Where the proxy goes: on the service this Mac goes out through, or - when there is no network at all, which
    /// is exactly the case this is for - on every service there is, so whichever of them macOS keeps in mind
    /// carries it.
    static func proxyServices() -> [String] {
        if let active = activeService() { return [active] }
        return services()
    }

    /// Points this Mac's traffic at the forwarded port, or stops doing that.
    ///
    /// HTTP and HTTPS proxies, not SOCKS: in a SOCKS request the Mac has to look the host name up itself, and over
    /// a cable with no network of its own there is nobody to ask (that was "no internet" with a working tunnel). An
    /// HTTP proxy gets the name inside the request and the phone resolves it.
    static func setProxy(_ service: String, on: Bool) -> Answer {
        if on {
            run("/usr/sbin/networksetup", ["-setwebproxy", service, "127.0.0.1", String(port)])
            run("/usr/sbin/networksetup", ["-setsecurewebproxy", service, "127.0.0.1", String(port)])
            let web = run("/usr/sbin/networksetup", ["-setwebproxystate", service, "on"])
            let secure = run("/usr/sbin/networksetup", ["-setsecurewebproxystate", service, "on"])
            run("/usr/sbin/networksetup", ["-setsocksfirewallproxystate", service, "off"]) // not used: see above
            return Answer(ok: web.status == 0 && secure.status == 0,
                          text: web.text.isEmpty ? secure.text : web.text)
        }
        run("/usr/sbin/networksetup", ["-setwebproxystate", service, "off"])
        let r = run("/usr/sbin/networksetup", ["-setsecurewebproxystate", service, "off"])
        run("/usr/sbin/networksetup", ["-setsocksfirewallproxystate", service, "off"])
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
        let greeting: [UInt8] = [0x05, 0x01, 0x00]   // SOCKS5, one method offered: no authentication
        guard write(fd, greeting, 3) == 3 else { return false }
        var p = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        guard poll(&p, 1, 1200) > 0 else { return false }
        var answer = [UInt8](repeating: 0, count: 2)
        guard read(fd, &answer, 2) == 2 else { return false }
        return answer[0] == 0x05 && answer[1] == 0x00
    }

    /// Does this Mac reach the internet by itself (its own Wi-Fi or Ethernet)? Plain TCP connects, no proxy and no
    /// DNS involved, with a short timeout: the phone's internet is only worth taking when there is none. Several
    /// public addresses are tried, since one of them may be blocked on a particular network.
    static func ownInternet() -> Bool {
        for target in ["1.1.1.1", "8.8.8.8", "9.9.9.9", "77.88.8.8"] where reachable(target) { return true }
        return false
    }

    private static func reachable(_ ip: String) -> Bool {
        let fd = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = UInt16(443).bigEndian
        addr.sin_addr.s_addr = inet_addr(ip)
        let r = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if r == 0 { return true }
        guard errno == EINPROGRESS else { return false }
        var p = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
        guard poll(&p, 1, 1500) > 0 else { return false }
        var err: Int32 = 0
        var len = socklen_t(MemoryLayout<Int32>.size)
        getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &len)
        return err == 0
    }
}

/// The internet part of the cable switch. Driven by [CableLink]: while the cable is up and the Mac has no internet
/// of its own, the port is forwarded, macOS is told to use the proxy, and both are taken back the moment the phone
/// stops answering or the app quits - a Mac left with a proxy that leads nowhere has no internet at all.
@MainActor
final class CableInternet {
    static let shared = CableInternet()

    private var timer: Timer?
    private var busy = false
    private var wanted = false
    /// What we turned on, so it can be turned off again: the adb pipe and the services whose proxy we set.
    private var pipe: (serial: String, port: UInt16)?
    private var services: [String] = []
    /// The Mac had internet of its own, so the phone's was not taken (said once, not every four seconds).
    private var idleBecauseOwnInternet = false

    private init() {
        // Quitting must not leave the Mac pointing at a proxy that died with the app.
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification,
                                               object: nil, queue: nil) { _ in
            MainActor.assumeIsolated { CableInternet.shared.offNow() }
        }
    }

    /// The cable switch went on or off.
    func setEnabled(_ on: Bool) {
        wanted = on
        if on { start() } else { stop() }
    }

    private func start() {
        guard wanted, timer == nil else { return }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
            Task { @MainActor in await CableInternet.shared.tick() }
        }
        Task { await tick() }
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        idleBecauseOwnInternet = false
        offNow()
    }

    private func tick() async {
        guard wanted, !busy else { return }
        busy = true
        defer { busy = false }

        // Already working: the proxy is set and the phone answers.
        if !services.isEmpty, await CableNet.detached({ CableNet.socksAlive() }) { return }

        await off()

        // The Mac has internet of its own: Wi-Fi must not be sent through the phone's mobile data.
        if await CableNet.detached({ CableNet.ownInternet() }) {
            if !idleBecauseOwnInternet {
                idleBecauseOwnInternet = true
                CableLink.shared.setStatus(nil)
            }
            return
        }
        idleBecauseOwnInternet = false

        guard Cable.binary != nil else { return }   // adb travels with the app, so this cannot really happen
        let list = await Cable.run(["devices"], timeout: 20)
        guard let serial = Cable.parseDevices(list.text).ready.first else { return }   // CableLink says "no phone"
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
            CableLink.shared.setStatus(tr("The phone did not answer: open AirBridge on it"))
            return
        }
        let targets = await CableNet.detached { CableNet.proxyServices() }
        guard !targets.isEmpty else {
            await off()
            CableLink.shared.setStatus(tr("Could not turn the proxy on: {0}", "no network service"))
            return
        }
        var failure = ""
        for svc in targets {
            let res = await CableNet.detached { CableNet.setProxy(svc, on: true) }
            if !res.ok { failure = res.text }
        }
        guard failure.isEmpty else {
            await off()
            CableLink.shared.setStatus(tr("Could not turn the proxy on: {0}", failure))
            return
        }
        services = targets
        CableLink.shared.setStatus(tr("The Mac is online through the phone"))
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
    }

    private func turnProxyOff() {
        guard !services.isEmpty else { return }
        let list = services
        services = []
        for svc in list { CableNet.setProxy(svc, on: false) }
    }
}

extension CableNet {
    /// Keeps the settings window responsive while a tool runs (networksetup and a socket probe both take a moment).
    static func detached<T: Sendable>(_ body: @escaping @Sendable () -> T) async -> T {
        await Task.detached(priority: .utility, operation: body).value
    }
}

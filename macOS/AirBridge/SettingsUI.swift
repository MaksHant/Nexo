import SwiftUI
import Darwin

/// One setting: an icon tile, a title (and optional hint), and a soft switch whose knob springs across and
/// shows a tick when on. Calm colours, playful motion; the whole row is the click target.
struct SettingToggleRow: View {
    let icon: String
    let title: String
    var hint: String? = nil
    @Binding var isOn: Bool
    var enabled: Bool = true
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.62)) { isOn.toggle() }
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.primary.opacity(isOn ? 0.14 : 0.07))
                    Image(systemName: icon)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(isOn ? .primary : .secondary)
                        .symbolEffect(.bounce, value: isOn)
                }
                .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.callout).foregroundStyle(.primary).lineLimit(2)
                    if let hint { Text(hint).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
                }
                Spacer(minLength: 8)
                SoftSwitch(isOn: isOn)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(hovering ? 0.06 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? tr("On") : tr("Off"))
        .accessibilityAddTraits(.isButton)
    }
}

/// The switch itself: graphite track when off, near-white when on, knob with a small tick.
struct SoftSwitch: View {
    let isOn: Bool
    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule().fill(isOn ? Color.primary.opacity(0.85) : Color.primary.opacity(0.14))
            Circle()
                .fill(isOn ? Color(nsColor: .windowBackgroundColor) : Color.white)
                .shadow(color: .black.opacity(0.25), radius: 1.5, y: 0.5)
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 7.5, weight: .heavy))
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .opacity(isOn ? 1 : 0)
                        .scaleEffect(isOn ? 1 : 0.4)
                )
                .padding(2)
        }
        .frame(width: 34, height: 20)
    }
}

/// A small pill button for secondary tools (Displays, Clipboard filters…).
struct ToolPill: View {
    let title: String
    let icon: String
    @State private var hovering = false
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(title)
        }
            .font(.caption)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(Color.primary.opacity(hovering ? 0.10 : 0.05)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08)))
            .contentShape(Capsule())
            .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
    }
}

/// A setting that opens something: icon tile, title and hint, and a small labelled button on the right.
struct SettingActionRow: View {
    let icon: String
    let title: String
    var hint: String? = nil
    let action: String
    let perform: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.07))
                    Image(systemName: icon).font(.system(size: 12.5, weight: .medium)).foregroundStyle(.secondary)
                }
                .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.callout).foregroundStyle(.primary).lineLimit(2)
                    if let hint { Text(hint).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
                }
                Spacer(minLength: 8)
                Text(action).font(.caption.weight(.medium))
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.1)))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(hovering ? 0.06 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .accessibilityLabel(title)
    }
}

/// The tabs of Settings.
enum SettingsTab: String, CaseIterable {
    case general, computers, phone, screenTime
    var title: String {
        switch self {
        case .general: tr("General")
        case .computers: tr("Computers")
        case .phone: tr("Phone")
        case .screenTime: tr("Screen time")
        }
    }
}

/// Tab switch: the highlight slides between the tabs.
struct SettingsTabs: View {
    @Binding var selection: String
    @Namespace private var pill
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 2) {
            ForEach(SettingsTab.allCases, id: \.rawValue) { t in
                let on = selection == t.rawValue
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.78)) { selection = t.rawValue }
                } label: {
                    Text(t.title)
                        .font(.caption.weight(on ? .semibold : .regular))
                        .foregroundStyle(on ? Color(nsColor: .windowBackgroundColor) : .primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background {
                            if on { Capsule().fill(Color.primary.opacity(0.85)).matchedGeometryEffect(id: "tab", in: pill) }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Capsule().fill(Color.primary.opacity(0.07)))
    }
}

/// Settings: which corner of the screen the transfer cards use (also in a card's own menu: press and hold).
struct TransferCornerRow: View {
    @AppStorage(DropSettings.cornerKey) private var corner = HUDCorner.topRight.rawValue

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.07))
                Image(systemName: "rectangle.inset.topright.filled").font(.system(size: 12.5, weight: .medium)).foregroundStyle(.secondary)
            }
            .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(tr("Transfer cards")).font(.callout)
                Text(tr("Swipe one away to keep it in the menu bar")).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            Picker(tr("Transfer cards"), selection: $corner) {
                ForEach(HUDCorner.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
            .onChange(of: corner) { TransferHUD.shared.move(to: HUDCorner(rawValue: corner) ?? .topRight) }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}

// MARK: - Relay: the setting, and the "over the internet" flow

extension Relay {
    static func reachable() async -> Bool {
        let raw = address.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !raw.isEmpty, let url = URL(string: raw + "/v1/health") else { return false }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        guard let (_, response) = try? await URLSession.shared.data(for: req),
              let code = (response as? HTTPURLResponse)?.statusCode else { return false }
        return code == 200
    }
}

// MARK: - The simple mode: one switch, no rooms

/// While the switch is on, this Mac tells the relay it is online (so its paired devices can reach it) and looks
/// for the paired devices it is the one to dial. Nothing here runs when the switch is off.
@MainActor
final class RelayAuto {
    static let shared = RelayAuto()
    private var timer: Timer?
    private var busy = false
    private var hosting = false
    /// Since when a device waits for the server, so the phone has a moment to find this Mac on the local network
    /// first (it sweeps the addresses of this network by itself).
    private var waitingSince: [String: Date] = [:]
    private var soon = false

    var isOn: Bool { UserDefaults.standard.bool(forKey: Relay.onKey) }

    func setOn(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Relay.onKey)
        if on { start() } else { stop() }
    }

    func start() {
        guard isOn else { return }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { _ in
            Task { @MainActor in await RelayAuto.shared.tick() }
        }
        Task { await tick() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        hosting = false
        waitingSince = [:]
    }

    private func tick() async {
        guard isOn, !busy else { return }
        busy = true
        defer { busy = false }

        // A pipe that died (the relay restarted, the network changed) is no pipe at all: announce again.
        if hosting && !PeerManager.shared.relayHostAlive() { hosting = false }

        if !hosting {
            do {
                let room = try await Relay.here(id: Identity.id)
                PeerManager.shared.acceptRelay(room)
                hosting = true
                NSLog("AirBridge.Relay: on the relay, waiting for my devices")
            } catch {
                NSLog("AirBridge.Relay: failed: %@", error.localizedDescription)
            }
        }

        // Only the device with the smaller id dials, so two devices never dial each other through the relay at
        // once. The peer is known, so the key we share authenticates the session: no digits to compare.
        for p in PeerStore.shared.all() where p.id < Identity.id {
            if PeerManager.shared.hasReady(p.id) { waitingSince[p.id] = nil; continue }
            // Announces itself on this Wi-Fi right now: the local network is the road to take, not the server.
            if AppModel.shared.hosts.contains(where: { $0.id == p.id }) { waitingSince[p.id] = nil; continue }
            // A phone on the same network finds this Mac by itself (it sweeps the addresses while no relay session
            // is up), so the server is only used when it stays silent for a few seconds.
            let since = waitingSince[p.id] ?? Date()
            waitingSince[p.id] = since
            if Date().timeIntervalSince(since) < 5 { lookAgainSoon(); continue }
            if let room = try? await Relay.find(id: p.id) {
                PeerManager.shared.joinRelay(room, peerId: p.id)
            }
        }
    }

    /// Look again in a few seconds instead of waiting for the 20 s timer (the local network gets its chance first).
    private func lookAgainSoon() {
        guard !soon else { return }
        soon = true
        Task {
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            soon = false
            await tick()
        }
    }
}

/// Settings › "my server": its address, its key and the switch. Few lines, because the rest is automatic.
struct RelaySettingsSection: View {
    @AppStorage(Relay.addressKey) private var address = ""
    @AppStorage(Relay.keyKey) private var key = ""
    @AppStorage(Relay.onKey) private var on = false
    @AppStorage(ClipboardSync.autoSendKey) private var clipAuto = true

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "globe", title: tr("Connect through my server"),
                             hint: tr("When devices are not on the same Wi-Fi"), isOn: $on)
                .onChange(of: on) { _, v in RelayAuto.shared.setOn(v) }
            TextField("https://relay.example.com", text: $address)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
            SecureField(tr("Server key"), text: $key)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
            Divider().padding(.vertical, Theme.xs)
            SettingToggleRow(icon: "doc.on.clipboard", title: tr("Send copies by themselves"),
                             hint: tr("Sends what you copied to your devices."), isOn: $clipAuto)
            SettingActionRow(icon: "paperplane", title: tr("Send clipboard"), action: tr("Send")) {
                let sent = ClipboardSync.shared.sendCurrent()
                AppModel.shared.notice(sent ? tr("Sent") : tr("Nothing to send"))
            }
            Divider().padding(.vertical, Theme.xs)
            SendHotkeyRow()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Cable: a phone on the other end of a USB cable

/// The pipe over a USB cable. `adb forward` carries a port of this Mac to the port AirBridge listens on in the
/// phone, so the socket goes to 127.0.0.1 and no network is involved at all - the WebSocket upgrade, the 6
/// digits and the AES envelopes above it are exactly what they are on a local network.
nonisolated final class CableTransport: ByteTransport, @unchecked Sendable {
    private let inner: SocketTransport
    /// This Mac's end of the pipe: the port adb listens on for us.
    let port: UInt16

    var onReady: (() -> Void)?
    var onData: ((Data) -> Void)?
    var onEnd: ((Error?) -> Void)?
    var remoteHost: String? { inner.remoteHost }
    var remotePort: UInt16? { inner.remotePort }

    init(port: UInt16) {
        self.port = port
        // Not a local-network dial: 127.0.0.1 is right here, and the socket must not be tied to this Mac's
        // Wi-Fi interface (that binding is for Wi-Fi dials, and it would send this one out of the wrong door).
        inner = SocketTransport(host: "127.0.0.1", port: port, local: false)
    }

    func start(queue: DispatchQueue) {
        inner.onReady = { [weak self] in self?.onReady?() }
        inner.onData = { [weak self] data in self?.onData?(data) }
        inner.onEnd = { [weak self] e in self?.onEnd?(e) }
        inner.start(queue: queue)
    }

    func send(_ data: Data, completion: ((Bool) -> Void)?) { inner.send(data, completion: completion) }
    func cancel() { inner.cancel() }
}

/// adb, for the cable channel only. It is the user's own adb server (the one Android Studio uses), where the phone
/// is already allowed: a second server of our own would fight it for the cable and see nothing, and would ask the
/// user to allow this Mac all over again.
nonisolated enum Cable {
    /// The phone's own listener starts at 47632 (§2.2), so this Mac forwards from 10000 higher: clear of the
    /// ports AirBridge itself listens on.
    static let localBase: UInt16 = 57632
    static let phoneBase: UInt16 = 47632
    static let candidates = 10

    /// The switch in Settings, and where its one line of status travels (the panel keeps out of the UI's way).
    static let onKey = "AirBridge.cableOn"
    static let statusNote = Notification.Name("AirBridgeCableStatus")

    /// Where adb is: in this app (it travels with Pro mirroring), then the Android SDK, then Homebrew.
    static var binary: URL? {
        var paths: [String] = []
        if let bundled = Bundle.main.url(forResource: "adb", withExtension: nil) { paths.append(bundled.path) }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        paths += ["\(home)/Library/Android/sdk/platform-tools/adb", "/opt/homebrew/bin/adb", "/usr/local/bin/adb"]
        return paths.first { FileManager.default.isExecutableFile(atPath: $0) }.map { URL(fileURLWithPath: $0) }
    }

    static var supportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("AirBridge/Cable", isDirectory: true)
    }

    /// The environment for adb here: the ordinary adb server (the user's own HOME, so the key is the one the phone
    /// already trusts) with USB switched on - unlike Pro mirroring's own server, which runs with USB off.
    static func adbEnvironment() -> [String: String] {
        var env = ADB.environment(home: NSHomeDirectory(), logPath: supportDir.appendingPathComponent("adb.log").path)
        env.removeValue(forKey: "ANDROID_ADB_SERVER_PORT")
        env.removeValue(forKey: "ADB_USB")
        env.removeValue(forKey: "ADB_EMU")
        return env
    }

    /// `adb devices`: the phones on the cable and whether one is waiting for the user to allow this Mac. A phone
    /// reached over Wi-Fi is no use here (the point of this road is the cable), so those are left out.
    static func parseDevices(_ out: String) -> (ready: [String], waiting: Bool) {
        var ready: [String] = []
        var waiting = false
        for line in out.split(whereSeparator: \.isNewline) {
            let f = line.split(whereSeparator: \.isWhitespace).map(String.init)
            guard f.count >= 2 else { continue }
            if f[0].contains(":") || f[0].contains("_adb") { continue }   // 192.168.1.5:5555, adb-XXXX._adb-tls-connect…
            if f[1] == "device" { ready.append(f[0]) }
            if f[1] == "unauthorized" { waiting = true }
        }
        return (ready, waiting)
    }

    static func forward(_ serial: String, local: UInt16, remote: UInt16) -> [String] {
        ["-s", serial, "forward", "tcp:\(local)", "tcp:\(remote)"]
    }

    static func removeForward(_ serial: String, local: UInt16) -> [String] {
        ["-s", serial, "forward", "--remove", "tcp:\(local)"]
    }

    /// True when the forwarded port answers with silence: a WebSocket host waiting for our request. When
    /// nothing listens on the phone's side of that port, adb closes the connection at once.
    static func alive(port: UInt16) -> Bool {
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
        var ready = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        let r = poll(&ready, 1, 400)
        if r > 0 {
            var byte: UInt8 = 0
            return read(fd, &byte, 1) > 0   // a server never speaks first: bytes here are its end of the pipe
        }
        return r == 0                       // quiet: something is listening and waits for our request
    }

    /// Runs `adb <args>` off the caller's thread, up to `timeout` seconds.
    static func run(_ args: [String], timeout: TimeInterval = 10) async -> (status: Int32, text: String) {
        guard let bin = binary else { return (-1, "adb missing") }
        try? FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        let env = adbEnvironment()
        return await withCheckedContinuation { (cont: CheckedContinuation<(status: Int32, text: String), Never>) in
            let p = Process()
            p.executableURL = bin
            p.arguments = args
            p.environment = env
            p.currentDirectoryURL = supportDir
            let pipe = Pipe()
            p.standardOutput = pipe
            p.standardError = pipe
            p.standardInput = FileHandle.nullDevice
            let box = CableRunBox()
            p.terminationHandler = { proc in
                let out = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                box.finish((proc.terminationStatus, out), cont)
            }
            do { try p.run() } catch { box.finish((-1, error.localizedDescription), cont); return }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                if p.isRunning { p.terminate() }
            }
        }
    }

    /// Resumes the waiting caller exactly once: the timeout may race the exit.
    private final class CableRunBox: @unchecked Sendable {
        private let lock = NSLock()
        private var done = false
        func finish(_ r: (status: Int32, text: String),
                    _ c: CheckedContinuation<(status: Int32, text: String), Never>) {
            lock.lock(); defer { lock.unlock() }
            guard !done else { return }
            done = true
            c.resume(returning: r)
        }
    }
}

/// The switch in Settings › General: a phone on the other end of a USB cable. While it is on, this Mac looks for
/// that phone and takes both roads over the cable at once - the AirBridge channel itself (clipboard, files, the
/// screen, input) and, when the Mac has no internet of its own, the phone's internet as well. The phone needs
/// nothing but "USB debugging" allowed: AirBridge there already listens for a computer.
@MainActor
final class CableLink {
    static let shared = CableLink()

    private var timer: Timer?
    private var busy = false
    /// The pipe adb made for us: (serial, this Mac's port). Taken down when the cable goes or the switch does.
    private var pipe: (serial: String, local: UInt16)?
    /// The candidate that answered last time, tried first next time: one adb call in the common case.
    private var index = 0
    private(set) var statusText = ""

    var isOn: Bool { UserDefaults.standard.bool(forKey: Cable.onKey) }

    /// Called when the app starts: the switch is remembered, the pipes are not.
    func resumeIfOn() {
        guard isOn else { return }
        if timer == nil { start() }
        CableInternet.shared.setEnabled(true)
    }

    func setOn(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Cable.onKey)
        if on { start() } else { stop() }
    }

    func start() {
        guard isOn else { return }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in await CableLink.shared.tick() }
        }
        Task { await tick() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        setStatus(nil)
        CableInternet.shared.setEnabled(false)
        Task { await drop() }
    }

    private func tick() async {
        guard isOn, !busy else { return }
        busy = true
        defer { busy = false }

        // A pipe is up, or a pairing code is on screen: leave it alone, the session itself notices a dead cable.
        if PeerManager.shared.cableBusy() { return }

        await takeDownPipe()
        guard Cable.binary != nil else { return }   // adb travels with the app, so this cannot really happen
        // adb is asked every time: the cable may have been pulled or the phone's permission withdrawn.
        let list = await Cable.run(["devices"], timeout: 20)   // the first call starts the adb server
        let found = Cable.parseDevices(list.text)
        guard let serial = found.ready.first else {
            PeerManager.shared.dropCable()
            CableInternet.shared.setEnabled(false)   // no phone, no internet through it either
            setStatus(found.waiting ? tr("Allow USB debugging on the phone") : tr("No phone on the cable"))
            return
        }
        for step in 0..<Cable.candidates {
            let i = (index + step) % Cable.candidates
            let local = Cable.localBase + UInt16(i)
            _ = await Cable.run(Cable.forward(serial, local: local, remote: Cable.phoneBase + UInt16(i)), timeout: 8)
            guard Cable.alive(port: local) else {
                _ = await Cable.run(Cable.removeForward(serial, local: local), timeout: 5)
                continue
            }
            index = i
            pipe = (serial, local)
            setStatus(nil)
            PeerManager.shared.joinCable(port: local)
            // The same cable, the same phone: the internet comes with it (unless the Mac has its own).
            CableInternet.shared.setEnabled(true)
            return
        }
        PeerManager.shared.dropCable()
        CableInternet.shared.setEnabled(false)
        setStatus(tr("No phone on the cable"))
    }

    private func drop() async {
        await takeDownPipe()
        PeerManager.shared.dropCable()
    }

    private func takeDownPipe() async {
        guard let p = pipe else { return }
        pipe = nil
        _ = await Cable.run(Cable.removeForward(p.serial, local: p.local), timeout: 5)
    }

    /// The one line under the switch. Anyone who has something to say about the cable writes it here.
    func setStatus(_ text: String?) {
        statusText = text ?? ""
        NotificationCenter.default.post(name: Cable.statusNote, object: nil, userInfo: ["text": text ?? ""])
    }
}

/// Settings › the cable switch and its one line of status.
struct CableSettingsSection: View {
    @AppStorage(Cable.onKey) private var on = false
    @State private var status = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "cable.connector", title: tr("Connect over the USB cable"),
                             hint: tr("Works with no network at all"), isOn: $on)
                .onChange(of: on) { _, v in CableLink.shared.setOn(v) }
            if !status.isEmpty {
                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { status = CableLink.shared.statusText }
        .onReceive(NotificationCenter.default.publisher(for: Cable.statusNote)) { note in
            status = (note.userInfo?["text"] as? String) ?? ""
        }
    }
}

// MARK: - Settings as a window of its own

/// All of AirBridge's settings in one window, in four tabs: the panel in the menu bar keeps only the things
/// one reaches for every day (devices, transfers, mirroring, the QR code).
struct SettingsView: View {
    @ObservedObject var model: AppModel
    @AppStorage("MenuSettingsTab") private var settingsTab = SettingsTab.general.rawValue
    @AppStorage(DropSettings.dockEnabledKey) private var dockEnabled = true
    @AppStorage(DropSettings.autoHideKey) private var autoHideCards = true
    @AppStorage(Updater.checkKey) private var updateCheck = true
    @AppStorage(PhoneNotifSettings.showNotifsKey) private var showPhoneNotifs = true
    @AppStorage(MacNotifSource.shareKey) private var shareMacNotifs = true
    @AppStorage(PhoneNotifSettings.showCallsKey) private var showPhoneCalls = true
    @AppStorage(PhoneNotifSettings.soundsKey) private var phoneSounds = true
    @AppStorage(DevicePowerSources.showKey) private var showPhoneBattery = true
    @AppStorage(ScreenTimeHub.trackKey) private var trackScreenTime = true
    @AppStorage("castCaptureKeyboard") private var castCapture = true
    @AppStorage("castKeyStyle") private var castKeyStyle = "home"

    var body: some View {
        let tab = SettingsTab(rawValue: settingsTab) ?? .general
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SettingsTabs(selection: $settingsTab)
                    .padding(.bottom, Theme.xs)
                switch tab {
                case .general:
                    dropSettingsSection
                    RelaySettingsSection()
                    CableSettingsSection()
                    if !model.screenCaptureAllowed {
                        Button { model.requestScreenCapture() } label: {
                            Label(tr("Let phones show this Mac's screen…"), systemImage: "rectangle.on.rectangle")
                        }
                    }
                    Divider().padding(.vertical, Theme.xs)
                    HotkeySettingsRow()
                case .computers: castKeyboardSection
                case .phone: phoneSettingsSection
                case .screenTime: screenTimeSettingsSection
                }
            }
            .buttonStyle(MenuRowButtonStyle())
            .padding(Theme.md)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 460, height: 560)
    }

    private var dropSettingsSection: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "tray.and.arrow.down", title: tr("Drop dock"),
                             hint: tr("Drag files to the menu bar icon to send them"), isOn: $dockEnabled)
            SettingToggleRow(icon: "clock.arrow.circlepath", title: tr("Tidy up finished transfers"),
                             hint: tr("Hide their cards after 5 seconds"), isOn: $autoHideCards)
                .onChange(of: autoHideCards) { TransferHUD.shared.settingsChanged() }
            TransferCornerRow()
            SettingToggleRow(icon: "arrow.down.circle", title: tr("Tell me about new versions"),
                             hint: tr("Looks when AirBridge starts. Nothing about you or this Mac is sent"), isOn: $updateCheck)
                .onChange(of: updateCheck) { updateCheck ? Updater.shared.look() : Updater.shared.later() }
            SettingToggleRow(icon: "power", title: tr("Open at login"), hint: tr("Phones reconnect and screen time counts from the start"),
                             isOn: Binding(get: { LoginItem.isOn }, set: { LoginItem.set($0) }))
            LanguageRow()
            SettingActionRow(icon: "keyboard", title: tr("Tips and shortcuts"), hint: tr("What AirBridge can do, and the keys for it"),
                             action: tr("Open")) { TipsWindow.shared.show() }
            SettingActionRow(icon: "checklist", title: tr("Set up AirBridge"), hint: tr("Permissions, widgets and pairing, step by step"),
                             action: tr("Open")) { SetupGuideWindow.shared.show() }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Theme.xs)
    }

    private var castKeyboardSection: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "keyboard", title: tr("Capture keyboard in full screen"),
                             hint: tr("⌘Tab, ⌘Space and every shortcut go to the computer you're controlling"), isOn: $castCapture)
            SettingToggleRow(icon: "command", title: tr("Shortcuts like this Mac"),
                             hint: tr("⌘C copies on Windows and Linux too; off: keys as printed"),
                             isOn: Binding(get: { castKeyStyle == "home" }, set: { castKeyStyle = $0 ? "home" : "printed" }))
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Theme.xs)
    }

    private var phoneSettingsSection: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "bell.badge", title: tr("Phone notifications"), hint: tr("Show them on this Mac"), isOn: $showPhoneNotifs)
            SettingToggleRow(icon: "bell.and.waves.left.and.right", title: tr("This Mac's notifications"),
                             hint: MacNotifSource.readable ? tr("Show them on your other computers") : tr("Show them on your other computers (needs Full Disk Access)"),
                             isOn: $shareMacNotifs)
                .onChange(of: shareMacNotifs) { _, _ in MacNotifSource.shared.settingsChanged() }
            SettingToggleRow(icon: "phone", title: tr("Phone calls"), hint: tr("See and answer calls here"), isOn: $showPhoneCalls)
            RingModeSetting().disabled(!showPhoneCalls).opacity(showPhoneCalls ? 1 : 0.45)
            SettingToggleRow(icon: "speaker.wave.2", title: tr("Sounds"), hint: tr("Play a sound for phone notifications"),
                             isOn: $phoneSounds, enabled: showPhoneNotifs || showPhoneCalls)
            SettingToggleRow(icon: "battery.75percent", title: tr("Phone battery"), hint: tr("List it in the Batteries widget"),
                             isOn: $showPhoneBattery)
                .onChange(of: showPhoneBattery) { _, _ in DevicePowerSources.shared.refresh() }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Theme.xs)
    }

    private var screenTimeSettingsSection: some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            SettingToggleRow(icon: "hourglass", title: tr("This Mac's screen time"), hint: tr("Count it for the AirBridge widget"),
                             isOn: $trackScreenTime)
                .onChange(of: trackScreenTime) { _, _ in LocalScreenTime.shared.settingChanged() }
            SettingActionRow(icon: "clock.arrow.circlepath", title: tr("This Mac's past screen time"),
                             hint: LocalScreenTime.shared.historyAvailable ? tr("Read from macOS's own records") : tr("Needs Full Disk Access to fill in the whole day"),
                             action: LocalScreenTime.shared.historyAvailable ? tr("On") : tr("Turn on")) {
                if !LocalScreenTime.shared.historyAvailable,
                   let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                    NSWorkspace.shared.open(url)
                }
                LocalScreenTime.shared.refreshHistory(force: true)
            }
            SettingActionRow(icon: "chart.bar.xaxis", title: tr("Screen Time"), hint: tr("Every device, day by day"), action: tr("Open")) {
                ScreenTimeWindow.shared.show()
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Theme.xs)
    }
}

/// The window that holds [SettingsView]: opened by the button in the menu bar panel. One window, brought forward
/// every time.
@MainActor final class SettingsWindow: NSObject, NSWindowDelegate {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    func show() {
        AppWindows.closeMenuPanel()
        if window == nil {
            let host = NSHostingView(rootView: LanguageRoot { SettingsView(model: .shared) })
            host.sizingOptions = []
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 560),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable],
                             backing: .buffered, defer: false)
            w.title = tr("Settings")
            w.isReleasedWhenClosed = false
            w.contentView = host
            w.delegate = self
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) { window = nil }
}

import Foundation

extension Relay {
    /// A paired device told us its server. A device that was paired straight over the network — no QR code in
    /// between — has no other way to learn the address and the key, so the pair passes them along inside the
    /// already encrypted session. What the user typed in here always wins: we only take theirs when we have none.
    static func adopt(_ msg: [String: Any]) {
        guard address.isEmpty,
              let addr = msg.str("addr")?.trimmingCharacters(in: .whitespacesAndNewlines), !addr.isEmpty else { return }
        address = addr
        if let k = msg.str("key")?.trimmingCharacters(in: .whitespacesAndNewlines), !k.isEmpty { key = k }
        onMain { RelayAuto.shared.setOn(true) }
    }

    /// What we tell a device we are paired with: our own server, if the user set one up (empty otherwise).
    static var announcement: [String: Any]? {
        let a = address
        guard !a.isEmpty else { return nil }
        return ["t": "relay_info", "addr": a, "key": key]
    }
}

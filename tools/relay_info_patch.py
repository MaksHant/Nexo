#!/usr/bin/env python3
"""Sends the relay (server) settings along when two devices pair over the network, without a QR code.

    python3 tools/relay_info_patch.py            # show what would change
    python3 tools/relay_info_patch.py --apply

The QR code carries the server address and key; a pairing made by picking the device in the list (6 digits) has no
code in it. So after a session is ready the pair says one more thing, inside the encrypted session:
    {"t": "relay_info", "addr": "https://…", "key": "…"}
and the other side takes it only if it has no server of its own (what the user typed always wins).
"""
import io
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
APPLY = "--apply" in sys.argv

MAC_SESSION = "macOS/AirBridge/Net/Session.swift"
MAC_PEERS = "macOS/AirBridge/Net/PeerManager.swift"
ANDROID_HUB = "android/app/src/main/java/com/shazan/airbridge/connection/ConnectionHub.kt"
ANDROID_RELAY = "android/app/src/main/java/com/shazan/airbridge/connection/transport/Relay.kt"

EDITS = [
    # macOS: route the message
    (MAC_SESSION,
     """        switch t {
        case "ping":""",
     """        switch t {
        case "relay_info":
            Relay.adopt(msg) // the paired device's own server, for a pairing made without a QR code
        case "ping":"""),

    # macOS: send it once the session is ready
    (MAC_PEERS,
     """        connectors[s.peerId]?.sessionReady(s)
        tidyOlderEntries(for: s)""",
     """        // Our own server, so a device paired straight over the network (no QR code) learns it as well.
        if let info = Relay.announcement { s.send(info) }
        connectors[s.peerId]?.sessionReady(s)
        tidyOlderEntries(for: s)"""),

    # Android: route the message
    (ANDROID_HUB,
     """        when {
            t == "clip" -> ClipboardSync.onRemote(s, m)""",
     """        when {
            t == "relay_info" -> com.shazan.airbridge.connection.transport.Relay.adopt(app, m)
            t == "clip" -> ClipboardSync.onRemote(s, m)"""),

    # Android: send it once the session is ready
    (ANDROID_HUB,
     """    fun onReady(s: Session) {
        val id = s.peerId ?: return""",
     """    fun onReady(s: Session) {
        val id = s.peerId ?: return
        // Our own server, so a device paired straight over the network (no QR code) learns it as well.
        com.shazan.airbridge.connection.transport.Relay.announcement(app)?.let { s.send(it) }"""),

    # Android: adopt / announce
    (ANDROID_RELAY,
     """    /** "I am online at this id": the peer that dials us finds us by it, no room name or PIN involved. */""",
     """    /**
     * A paired device told us its server. A phone paired straight over the network - no QR code in between - has
     * no other way to learn the address and the key; the pair passes them along inside the encrypted session.
     * What the user typed in wins: only taken when this phone has none.
     */
    fun adopt(context: Context, msg: JSONObject) {
        if (address(context).isNotBlank()) return
        val a = msg.optString("addr").trim()
        if (a.isEmpty()) return
        setAddress(context, a)
        val k = msg.optString("key").trim()
        if (k.isNotEmpty()) setKey(context, k)
        RelayAuto.setOn(context, true)
    }

    /** What this phone tells a device it is paired with: its own server, if the user set one up. */
    fun announcement(context: Context): JSONObject? {
        val a = address(context)
        if (a.isBlank()) return null
        return JSONObject().put("t", "relay_info").put("addr", a).put("key", key(context))
    }

    /** "I am online at this id": the peer that dials us finds us by it, no room name or PIN involved. */"""),
]


def main():
    total = 0
    by_file = {}
    for rel, old, new in EDITS:
        by_file.setdefault(rel, []).append((old, new))
    for rel, pairs in by_file.items():
        path = os.path.join(ROOT, rel)
        with io.open(path, encoding="utf-8") as f:
            text = f.read()
        changed = 0
        for old, new in pairs:
            if new in text:
                continue
            if old not in text:
                print(f"{rel}: не нашёл кусок:\n{old[:120]}…")
                continue
            text = text.replace(old, new, 1)
            changed += 1
        print(f"{rel}: {changed} замен")
        total += changed
        if APPLY and changed:
            with io.open(path, "w", encoding="utf-8", newline="") as f:
                f.write(text)
    print(f"{'applied' if APPLY else 'would change'}: {total}")
    if not APPLY:
        print("run again with --apply")


if __name__ == "__main__":
    main()

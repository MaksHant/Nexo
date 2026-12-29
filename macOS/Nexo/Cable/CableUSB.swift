import Foundation
import IOKit

/// The USB side of the cable-internet idea: what an Android phone in "USB tethering" mode looks like to this Mac.
///
/// Nothing is opened and nothing is claimed here — it only reads the IORegistry, so it needs no root and cannot
/// disturb anything. Stage 1: find the phone's tethering interface and see which pipes it has.
enum CableUSB {
    /// USB class numbers of an RNDIS interface: 224 = wireless controller, subclass 2 = RNDIS, protocol 255.
    static let rndisClass = 224
    static let rndisSubclass = 2

    /// One USB interface the system knows about, with its pipes.
    struct Interface {
        var number: Int
        var vid: Int
        var pid: Int
        var cls: Int
        var sub: Int
        var proto: Int
        /// "Nothing Phone (3)" and the like, as the device names itself.
        var name: String
        /// One line per pipe (endpoint): address, direction and type.
        var pipes: [String]

        var isRNDIS: Bool { cls == rndisClass && sub == rndisSubclass }
        var vendorProduct: String { String(format: "%04x:%04x", vid, pid) }
    }

    /// Every USB interface on the system right now.
    static func interfaces() -> [Interface] {
        var found: [Interface] = []
        guard let matching = IOServiceMatching("IOUSBHostInterface") else { return found }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return found }
        defer { IOObjectRelease(iterator) }

        while true {
            let service = IOIteratorNext(iterator)
            if service == 0 { break }
            defer { IOObjectRelease(service) }

            let props = properties(of: service)
            let number = int(props["bInterfaceNumber"])
            let cls = int(props["bInterfaceClass"])
            let sub = int(props["bInterfaceSubClass"])
            let proto = int(props["bInterfaceProtocol"])
            var name = (props["USB Product Name"] as? String) ?? ""
            if name.isEmpty { name = (props["kUSBProductString"] as? String) ?? "" }
            found.append(Interface(number: number,
                                   vid: int(props["idVendor"]),
                                   pid: int(props["idProduct"]),
                                   cls: cls, sub: sub, proto: proto,
                                   name: name,
                                   pipes: pipes(of: service)))
        }
        return found.sorted { ($0.vid, $0.number) < ($1.vid, $1.number) }
    }

    /// The interfaces that speak RNDIS: the phone's USB tethering, if it is on.
    static func tethers() -> [Interface] { interfaces().filter(\.isRNDIS) }

    /// A text report for the debug dump (`nexo://debug/usb_dump?out=/tmp/usb.txt`).
    static func dump() -> String {
        let all = interfaces()
        var lines = ["USB interfaces: \(all.count)"]
        for i in all {
            let mark = i.isRNDIS ? "   <-- RNDIS (USB tethering)" : ""
            lines.append("")
            lines.append("interface #\(i.number)  \(i.vendorProduct)  class \(i.cls)/\(i.sub)/\(i.proto)\(mark)")
            if !i.name.isEmpty { lines.append("  name: \(i.name)") }
            if i.pipes.isEmpty {
                lines.append("  pipes: none")
            } else {
                for p in i.pipes { lines.append("  pipe: \(p)") }
            }
        }
        lines.append("")
        lines.append("tethering interfaces right now: \(all.filter(\.isRNDIS).count)")
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - the registry itself

    private static func properties(of service: io_registry_entry_t) -> [String: Any] {
        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = unmanaged?.takeRetainedValue() as? [String: Any] else { return [:] }
        return dict
    }

    private static func int(_ value: Any?) -> Int {
        if let n = value as? NSNumber { return n.intValue }
        if let s = value as? String { return Int(s) ?? -1 }
        return -1
    }

    /// The pipes (endpoints) that hang off an interface: bulk IN/OUT are the ones the data will go through.
    private static func pipes(of service: io_registry_entry_t) -> [String] {
        var out: [String] = []
        var iterator: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(service, kIOServicePlane, &iterator) == KERN_SUCCESS else { return out }
        defer { IOObjectRelease(iterator) }
        while true {
            let child = IOIteratorNext(iterator)
            if child == 0 { break }
            defer { IOObjectRelease(child) }
            let props = properties(of: child)
            // The registry spells the pipe's own properties in several ways across macOS versions: take what is
            // there and print it all, so the dump says exactly what this system offers.
            let cls = (props["IOClass"] as? String) ?? "?"
            if cls.contains("Pipe") || props["bEndpointAddress"] != nil || props["endpoint address"] != nil {
                var bits: [String] = []
                for key in ["bEndpointAddress", "endpoint address", "address", "bEndpointType", "type",
                            "bMaxPacketSize", "maxPacketSize", "bInterval", "interval", "direction"] {
                    if let v = props[key] { bits.append("\(key)=\(v)") }
                }
                out.append(bits.isEmpty ? cls : "\(cls): " + bits.joined(separator: " "))
            }
        }
        return out
    }
}

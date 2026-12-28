import AppKit
import SwiftUI

// Nexo's night design language, shared by its windows (Screen Time, Notifications, …): a near-black page with a hint
// of blue-green, a slightly lifted card surface, neon hairlines and a green-to-blue accent that glows a little.
// The greens and blues are the ones on the app icon; the light appearance stays quiet (same layout, no glow).

enum Ink {
    private static func dyn(_ dark: UInt32, _ light: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { a in
            let v = a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
    /// True in the dark appearance (where the neon shows).
    static var dark: Bool { NSApp?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }

    static let page = dyn(0x05070B, 0xF2F6F7)
    static let surface = dyn(0x0B1118, 0xFFFFFF)
    static let raised = dyn(0x131C26, 0xEDF2F5)
    static let hairline = dyn(0x1E3A3C, 0xD6E4E4)
    static let text = dyn(0xF2FBFF, 0x0B1218)
    static let secondary = dyn(0x8FA6B8, 0x51606B)
    static let tertiary = dyn(0x5E7386, 0x94A3AE)
    static let track = dyn(0x16202B, 0xE6EDF0)

    /// The icon's green and blue: every accent in the app comes from these two.
    static let neon = dyn(0x3EE7C8, 0x1FA98F)
    static let neonBlue = dyn(0x2E9BFF, 0x1F6FD0)
    static var gradient: LinearGradient {
        LinearGradient(colors: [neon, neonBlue], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    /// The light a switched-on thing throws around itself.
    static var glow: Color { neon.opacity(dark ? 0.35 : 0.0) }

    /// Device groups, by lightness.
    static let mac = dyn(0xE6F6FF, 0x27272A)
    /// The picked segment: the accent itself.
    static let pill = dyn(0x3EE7C8, 0x27272A)
    static let onPill = dyn(0x04140F, 0xFFFFFF)
    static let mobile = dyn(0x7FD8FF, 0x71717A)
    static let other = dyn(0x3E5A70, 0xB4B4BC)

    static func series(_ g: STFilter) -> Color {
        switch g {
        case .mobile: mobile
        case .mac: mac
        default: other
        }
    }

    /// Categories in five steps, most used lightest.
    static func step(_ i: Int) -> Color {
        [text, dyn(0xB8F5E9, 0x3F3F46), mobile, dyn(0x4E7A86, 0x9A9AA2), other][min(max(0, i), 4)]
    }

    static let radius: CGFloat = 14
}

/// Small spaced capitals — in the accent colour, like a label on a panel.
struct Eyebrow: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10.5, weight: .semibold))
            .tracking(1.0)
            .foregroundStyle(Ink.neon)
    }
}

/// A card: lifted surface, a hairline that glows a little in the dark, and a soft shadow in the accent colour.
struct Panel<Content: View>: View {
    var padding: CGFloat = 24
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Ink.radius, style: .continuous).fill(Ink.surface))
            .overlay(RoundedRectangle(cornerRadius: Ink.radius, style: .continuous)
                .strokeBorder(Ink.gradient.opacity(Ink.dark ? 0.45 : 0.0), lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: Ink.radius, style: .continuous)
                .strokeBorder(Ink.hairline, lineWidth: Ink.dark ? 0 : 1))
            .shadow(color: Ink.glow, radius: 16, y: 4)
    }
}

struct PanelTitle: View {
    let title: String
    var detail: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Ink.text)
            if let detail { Text(detail).font(.system(size: 12)).foregroundStyle(Ink.tertiary) }
        }
    }
}

/// Segmented choice: the picked one is an accent pill that slides; the rest are quiet text.
struct Segmented<T: Hashable>: View {
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    var small = false
    @Namespace private var ns
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { item in
                let on = item == selection
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { selection = item }
                } label: {
                    Text(title(item))
                        .font(.system(size: small ? 11.5 : 12.5, weight: on ? .semibold : .medium))
                        .foregroundStyle(on ? Ink.onPill : Ink.secondary)
                        .padding(.horizontal, small ? 11 : 14)
                        .padding(.vertical, small ? 5 : 6)
                        .background {
                            if on {
                                Capsule().fill(Ink.pill)
                                    .matchedGeometryEffect(id: "seg", in: ns)
                                    .shadow(color: Ink.glow, radius: 8)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Ink.raised))
        .overlay(Capsule().strokeBorder(Ink.hairline, lineWidth: 1))
    }
}

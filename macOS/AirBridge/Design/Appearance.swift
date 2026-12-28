import AppKit
import SwiftUI

/// Which look the app uses: the Mac's own (what it is set to), light, or dark. Chosen in Settings › Appearance.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: tr("Like this Mac")
        case .light: tr("Light")
        case .dark: tr("Dark")
        }
    }

    var icon: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

enum Appearance {
    static let key = "Nexo.appearance"

    static var mode: AppearanceMode {
        AppearanceMode(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .system
    }

    static var colorScheme: ColorScheme? {
        switch mode {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }

    /// Applies the picked appearance to the whole app: the menu bar panel and every window it opens, not just the
    /// settings window (`preferredColorScheme` only reached the view it was put on).
    static func apply() {
        switch mode {
        case .light: NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp?.appearance = NSAppearance(named: .darkAqua)
        case .system: NSApp?.appearance = nil
        }
    }
}

/// Watches the setting, so switching it in Settings takes effect at once.
///
/// "Like this Mac" is passed as the Mac's own scheme rather than as nil: SwiftUI remembers the last non-nil
/// preferredColorScheme, so nil did not switch back from light to the system's dark.
private struct NexoAppearance: ViewModifier {
    @AppStorage(Appearance.key) private var mode = AppearanceMode.system.rawValue

    /// What the Mac itself is set to (the system's own switch, not this window's appearance).
    private var systemIsDark: Bool {
        UserDefaults.standard.string(forKey: "AppleInterfaceStyle")?.lowercased() == "dark"
    }

    func body(content: Content) -> some View {
        let scheme: ColorScheme
        switch AppearanceMode(rawValue: mode) ?? .system {
        case .light: scheme = .light
        case .dark: scheme = .dark
        case .system: scheme = systemIsDark ? .dark : .light
        }
        return content.preferredColorScheme(scheme)
    }
}

extension View {
    /// Applies the appearance picked in Settings (or leaves the Mac's own).
    func nexoAppearance() -> some View { modifier(NexoAppearance()) }
}

/// The settings row: an icon, a name and a three-way picker.
struct AppearanceRow: View {
    @AppStorage(Appearance.key) private var mode = AppearanceMode.system.rawValue

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.07))
                Image(systemName: mode == AppearanceMode.dark.rawValue ? "moon" : (mode == AppearanceMode.light.rawValue ? "sun.max" : "circle.lefthalf.filled"))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(tr("Appearance")).font(.callout)
                // The hint says which one is on, not what the three buttons could do.
                Text(AppearanceMode(rawValue: mode)?.title ?? "")
                    .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            // Three little buttons instead of a menu: a menu picker with a long item ("Like this Mac") is as wide
            // as that text and pushes the whole column out of the window.
            HStack(spacing: 2) {
                ForEach(AppearanceMode.allCases) { m in
                    let on = mode == m.rawValue
                    Button {
                        mode = m.rawValue
                    } label: {
                        Image(systemName: m.icon)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(on ? Color(nsColor: .windowBackgroundColor) : .secondary)
                            .frame(width: 26, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(on ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Color.clear)))
                            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help(m.title)
                    .accessibilityLabel(m.title)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(2)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06)))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .onChange(of: mode) { _, _ in Appearance.apply() }
    }
}

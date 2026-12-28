import SwiftUI

/// The panel's sky: a deep blue that turns to teal, with slow drifting snow (stars) drawn on a Canvas.
/// Nothing to download: the particles are a few dozen circles whose place depends only on the time.
struct PanelBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    /// A small deterministic "random" for particle i (so the sky looks the same every time the panel opens).
    private func rnd(_ i: Int, _ k: Int) -> Double {
        var x = UInt64(bitPattern: Int64(i &* 374_761_393 &+ k &* 668_265_263))
        x = (x ^ (x >> 13)) &* 1_274_126_177
        x = x ^ (x >> 16)
        return Double(x % 10_000) / 10_000.0
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(red: 0.04, green: 0.10, blue: 0.18), Color(red: 0.04, green: 0.20, blue: 0.26)]
                    : [Color(red: 0.88, green: 0.95, blue: 1.00), Color(red: 0.80, green: 0.95, blue: 0.96)],
                startPoint: .top, endPoint: .bottom)

            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                Canvas { context, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    for i in 0..<44 {
                        let speed = 0.012 + 0.045 * rnd(i, 1)
                        let sway = 0.02 + 0.03 * rnd(i, 3)
                        let x = (rnd(i, 2) + sin(t * (0.25 + 0.4 * rnd(i, 7)) + rnd(i, 8) * 6.283) * sway) * size.width
                        let y = ((rnd(i, 4) + t * speed).truncatingRemainder(dividingBy: 1.0)) * size.height
                        let r = 0.8 + 1.8 * rnd(i, 5)
                        let twinkle = 0.55 + 0.45 * sin(t * 1.7 + rnd(i, 9) * 6.283)
                        let alpha = (0.18 + 0.45 * rnd(i, 6)) * twinkle
                        let dot = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                        context.fill(dot, with: .color(scheme == .dark
                            ? Color.white.opacity(alpha)
                            : Color(red: 0.15, green: 0.45, blue: 0.55).opacity(alpha * 0.7)))
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

/// The tile that sits next to the panel's name: the icon's knot, in the panel's colours.
struct PanelTitleTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
            // Nexo's knot: two dots joined by a line — the same shape as the app icon.
            ZStack {
                Capsule().fill(Color.primary)
                    .frame(width: 25, height: 2.5)
                    .rotationEffect(.degrees(-45))
                Circle().fill(Color.primary).frame(width: 8, height: 8).offset(x: -8, y: 8)
                Circle().fill(Color.primary).frame(width: 8, height: 8).offset(x: 8, y: -8)
            }
        }
        .frame(width: 34, height: 34)
    }
}

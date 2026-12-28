import SwiftUI

/// The panel's sky: a deep blue that turns to teal, with stars that stand still and twinkle.
/// Nothing to download: the stars are a few dozen shapes whose place and brightness depend only on the time.
struct PanelBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    /// A small deterministic "random" for star i (so the sky is the same every time the panel opens).
    private func rnd(_ i: Int, _ k: Int) -> Double {
        var x = UInt64(bitPattern: Int64(i &* 374_761_393 &+ k &* 668_265_263))
        x = (x ^ (x >> 13)) &* 1_274_126_177
        x = x ^ (x >> 16)
        return Double(x % 10_000) / 10_000.0
    }

    /// A four-pointed star (the same shape as the app icon): a diamond with concave sides.
    private func star(at c: CGPoint, radius r: CGFloat) -> Path {
        var p = Path()
        let k = r * 0.18
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + k, y: c.y - k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(red: 0.04, green: 0.10, blue: 0.18), Color(red: 0.04, green: 0.20, blue: 0.26)]
                    : [Color(red: 0.64, green: 0.84, blue: 0.98), Color(red: 0.40, green: 0.78, blue: 0.84)],
                startPoint: .top, endPoint: .bottom)

            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                Canvas { context, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    // In the light theme the stars are sky-blue, not dark dots (dark ones read as dirt on white).
                    let ink = scheme == .dark ? Color.white : Color(red: 0.24, green: 0.60, blue: 0.76)
                    for i in 0..<64 {
                        // They stand still — only a hair of drift, so the sky does not look frozen.
                        let x = (rnd(i, 2) + sin(t * 0.15 + rnd(i, 8) * 6.283) * 0.004) * size.width
                        let y = (rnd(i, 4) + cos(t * 0.12 + rnd(i, 7) * 6.283) * 0.004) * size.height
                        let twinkle = 0.45 + 0.55 * sin(t * (0.6 + 0.9 * rnd(i, 9)) + rnd(i, 6) * 6.283)
                        let alpha = (0.25 + 0.55 * rnd(i, 1)) * twinkle
                        let big = i % 9 == 0                      // every ninth one is a proper little star
                        if big {
                            let r = 3.0 + 2.5 * rnd(i, 5)
                            context.fill(star(at: CGPoint(x: x, y: y), radius: r), with: .color(ink.opacity(alpha)))
                        } else {
                            let r = 0.5 + 0.9 * rnd(i, 5)
                            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                         with: .color(ink.opacity(alpha)))
                        }
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

/// The tile that sits next to the panel's name: the star of the Nexo Astra icon.
struct PanelTitleTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
            // The very sign the menu bar shows (two dots and the beam), drawn right here so it sits in the middle
            // of the tile; the 18 px picture from the asset was off-centre and its dot poked past the tile.
            Canvas { ctx, size in
                let s = min(size.width, size.height)
                let a = CGPoint(x: 0.26 * s, y: 0.74 * s)
                let b = CGPoint(x: 0.74 * s, y: 0.26 * s)
                var line = Path()
                line.move(to: a)
                line.addLine(to: b)
                ctx.stroke(line, with: .color(.primary),
                           style: StrokeStyle(lineWidth: 0.104 * s, lineCap: .round))
                let r = 0.165 * s
                for p in [a, b] {
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                             with: .color(.primary))
                }
            }
            .frame(width: 19, height: 19)
        }
        .frame(width: 34, height: 34)
    }
}

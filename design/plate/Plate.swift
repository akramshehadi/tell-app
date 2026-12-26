import SwiftUI

/// The multiple-exposure plate: two strips, 14 exposures each at equal time steps,
/// a millisecond scale on each strip, and a bracket at the largest gap.
struct PlateView: View {
    @Environment(\.theme) var t

    static let W: CGFloat = 1056
    static let H: CGFloat = 268

    let x0: CGFloat = 84          // left edge of the object at t = 0
    let ow: CGFloat = 80
    let oh: CGFloat = 60
    let travel: CGFloat = 876     // screen travel of the left edge
    let stripA: CGFloat = 34
    let stripB: CGFloat = 170
    let bracketY: CGFloat = 132

    func xl(_ p: Double) -> CGFloat { x0 + CGFloat(p) * travel }

    var body: some View {
        Canvas { ctx, size in
            draw(&ctx)
        }
        .frame(width: Self.W, height: Self.H)
    }

    func text(_ s: String, size: CGFloat, weight: Font.Weight = .regular, mono: Bool = true, color: Color, tracking: CGFloat = 0.4) -> Text {
        Text(s).font(mono ? .mono(size, weight) : .sans(size, weight)).tracking(tracking).foregroundColor(color)
    }

    func draw(_ ctx: inout GraphicsContext) {
        let rows: [(String, SpringCurve, Color, CGFloat)] = [
            ("A", Motion.a, t.amber, stripA),
            ("B", Motion.b, t.blue, stripB),
        ]

        // Exposures: earlier fainter, later brighter.
        for (_, sp, col, top) in rows {
            for i in 0..<14 {
                let tt = 0.52 * Double(i) / 13
                let f = CGFloat(i) / 13
                let rect = CGRect(x: xl(sp.progress(tt)), y: top, width: ow, height: oh)
                let path = RoundedRectangle(cornerRadius: 12, style: .continuous).path(in: rect)
                let fillA = (t.dark ? 0.085 : 0.06) + (t.dark ? 0.10 : 0.09) * f + (i == 13 ? 0.10 : 0)
                let strokeA = (t.dark ? 0.36 : 0.42) + (t.dark ? 0.64 : 0.58) * pow(f, 1.25)
                ctx.fill(path, with: .color(col.opacity(fillA)))
                ctx.stroke(path, with: .color(col.opacity(strokeA)), lineWidth: 1)
            }
        }

        // Strip letters (wordmark-scale glyphs).
        for (name, _, col, top) in rows {
            ctx.draw(Text(name).font(.sans(38, .light)).foregroundColor(col),
                     at: CGPoint(x: 0, y: top + oh / 2), anchor: .leading)
        }

        // Millisecond scales: minor tick every 10 ms, major every 40 ms (the exposures).
        func scale(sp: SpringCurve, col: Color, baseY: CGFloat, dir: CGFloat, labelY: CGFloat, labels: [Int]) {
            let first = xl(0) + ow / 2
            let last = xl(sp.progress(0.52)) + ow / 2
            var base = Path()
            base.move(to: CGPoint(x: first, y: baseY))
            base.addLine(to: CGPoint(x: last, y: baseY))
            ctx.stroke(base, with: .color(t.ink.opacity(0.30)), lineWidth: 0.5)
            for ms in stride(from: 0, through: 520, by: 10) {
                let x = xl(sp.progress(Double(ms) / 1000)) + ow / 2
                let major = ms % 40 == 0
                let isGap = ms == 100
                let len: CGFloat = isGap ? 12 : (major ? 8 : 4)
                var p = Path()
                p.move(to: CGPoint(x: x, y: baseY))
                p.addLine(to: CGPoint(x: x, y: baseY + dir * len))
                let c: Color = isGap ? col : t.ink.opacity(major ? 0.62 : 0.34)
                ctx.stroke(p, with: .color(c), lineWidth: isGap ? 1.25 : 0.75)
                if labels.contains(ms) {
                    ctx.draw(text(String(ms), size: 9.5, color: t.ink3, tracking: 0.3),
                             at: CGPoint(x: x, y: labelY), anchor: .center)
                }
            }
            let gx = xl(sp.progress(Motion.gapTime)) + ow / 2
            ctx.draw(text("100 ms", size: 10, weight: .medium, color: col, tracking: 0.4),
                     at: CGPoint(x: gx, y: labelY + (dir < 0 ? -1 : 1) * 1), anchor: .center)
        }
        scale(sp: Motion.a, col: t.amber, baseY: 26, dir: -1, labelY: 6, labels: [0, 40, 80, 120, 160, 200, 240])
        scale(sp: Motion.b, col: t.blue, baseY: 238, dir: 1, labelY: 259, labels: [0, 40, 80, 120, 160, 200])
        ctx.draw(text("ms", size: 9.5, color: t.ink3, tracking: 1.2), at: CGPoint(x: 0, y: 6), anchor: .leading)
        ctx.draw(text("ms", size: 9.5, color: t.ink3, tracking: 1.2), at: CGPoint(x: 0, y: 259), anchor: .leading)

        // Largest gap: dashed outlines at 100 ms and a bracket between the two strips.
        let pa = Motion.a.progress(Motion.gapTime), pb = Motion.b.progress(Motion.gapTime)
        let ghostA = CGRect(x: xl(pa), y: stripA, width: ow, height: oh)
        let ghostB = CGRect(x: xl(pb), y: stripB, width: ow, height: oh)
        let dash = StrokeStyle(lineWidth: 1, dash: [3, 3])
        ctx.stroke(RoundedRectangle(cornerRadius: 12, style: .continuous).path(in: ghostA), with: .color(t.amber), style: dash)
        ctx.stroke(RoundedRectangle(cornerRadius: 12, style: .continuous).path(in: ghostB), with: .color(t.blue), style: dash)

        let ax = ghostA.midX, bx = ghostB.midX
        var ga = Path(); ga.move(to: CGPoint(x: ax, y: stripA + oh)); ga.addLine(to: CGPoint(x: ax, y: bracketY))
        var gb = Path(); gb.move(to: CGPoint(x: bx, y: bracketY)); gb.addLine(to: CGPoint(x: bx, y: stripB))
        ctx.stroke(ga, with: .color(t.amber), lineWidth: 0.9)
        ctx.stroke(gb, with: .color(t.blue), lineWidth: 0.9)
        var br = Path()
        br.move(to: CGPoint(x: ax, y: bracketY)); br.addLine(to: CGPoint(x: bx, y: bracketY))
        br.move(to: CGPoint(x: ax, y: bracketY - 5)); br.addLine(to: CGPoint(x: ax, y: bracketY + 5))
        br.move(to: CGPoint(x: bx, y: bracketY - 5)); br.addLine(to: CGPoint(x: bx, y: bracketY + 5))
        ctx.stroke(br, with: .color(t.ink), lineWidth: 1.3)

        let label = Text("75 pt").font(.mono(13, .semibold)).foregroundColor(t.ink)
            + Text(" apart at ").font(.mono(13)).foregroundColor(t.ink2)
            + Text("100 ms").font(.mono(13, .semibold)).foregroundColor(t.ink)
        ctx.draw(label, at: CGPoint(x: bx + 18, y: bracketY), anchor: .leading)
    }
}

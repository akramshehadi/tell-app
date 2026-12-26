import SwiftUI

/// A 1-down 1-up staircase on a log scale: smaller after a right answer, larger after a wrong one.
/// Each step is a factor of 1.25. Level index k means delta = 40% / 1.25^k.
struct Staircase {
    static let start = 40.0
    static let factor = 1.25
    /// level index by round
    let levels: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 6, 7, 8, 7, 6, 7, 6, 7, 8, 7, 6, 7]
    func delta(_ k: Int) -> Double { Staircase.start / pow(Staircase.factor, Double(k)) }
    var deltas: [Double] { levels.map(delta) }
    /// A reversal is a round where the direction of change flips.
    var reversals: [Int] {
        var out: [Int] = []
        for i in 1..<(levels.count - 1) {
            let d0 = levels[i] - levels[i - 1], d1 = levels[i + 1] - levels[i]
            if d0 != 0, d1 != 0, (d0 > 0) != (d1 > 0) { out.append(i) }
        }
        return out
    }
    /// Mean of the last six reversals.
    var threshold: Double {
        let r = reversals.suffix(6).map { deltas[$0] }
        return r.reduce(0, +) / Double(r.count)
    }
}

struct LimitResultScreen: View {
    let th: Theme
    var body: some View {
        let sc = Staircase()
        let thr = sc.threshold
        let pct = Int(thr.rounded())
        let ms = Int((350 * thr / 100).rounded())
        let n = sc.levels.count
        let headline: Text = Text("\(Text("You can feel \(pct)%").foregroundColor(th.ink))\(Text(".").foregroundColor(th.accent))")
        // plot geometry
        let px0 = G.x(2), px1 = G.right
        let yT: CGFloat = 352, yB: CGFloat = 592
        let lo = 4.0, hi = 64.0
        let Y: (Double) -> CGFloat = { d in yB - CGFloat(log2(d / lo) / log2(hi / lo)) * (yB - yT) }
        let step = (px1 - px0) / CGFloat(n)
        let cx: (Int) -> CGFloat = { r in px0 + (CGFloat(r) + 0.5) * step }
        WindowFrame(th, title: "Tell \u{2014} Result") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Result", echo: "Slide  \u{00B7}  Limit  \u{00B7}  Duration")
                Layer {
                    cap(headline.font(HN.f("Bold", 112)).tracking(-4.5), size: 112, x: G.x(1), base: 152,
                        lsb: bearing("Y", "HelveticaNeue-Bold", 112))
                    cap("A \(pct)% change in duration. At 350 ms that is \(ms) ms.", HN.n("Medium", 24), size: 24,
                        color: th.ink, x: G.x(1), base: 196, tracking: -0.2)
                }
                FigureTable(th: th, cells: [
                    ("Rounds", "\(n)", "", 1, 3), ("Reversals", "\(sc.reversals.count)", "", 4, 3),
                    ("Threshold", String(format: "%.1f", thr), " %", 7, 3), ("In milliseconds", "\(ms)", " ms", 10, 3)], y: 222)

                // staircase
                Layer {
                    label("Staircase", th, x: G.x(1), base: 336, size: 9.5, color: th.ink, bold: true)
                    label("Delta in %, log scale, by round", th, x: G.x(3), base: 336, size: 9.5)
                    // legend, right aligned
                    canvas { ctx in
                        ctx.fill(Path(ellipseIn: CGRect(x: 860, y: 327, width: 9, height: 9)), with: .color(th.ink))
                        ctx.stroke(seg(1000, 332, 1036, 332), with: .color(th.accent), lineWidth: 2)
                    }
                    label("Reversal", th, x: 878, base: 336, size: 9.5)
                    label("Threshold", th, x: 1046, base: 336, size: 9.5, color: th.accent, bold: true)

                    canvas { ctx in
                        for v in [5.0, 20, 40] {
                            ctx.stroke(seg(G.margin + 60, Y(v), px1, Y(v)), with: .color(th.hair), lineWidth: 1)
                        }
                        ctx.stroke(seg(px0, yB, px1, yB), with: .color(th.ink), lineWidth: 1)
                        for r in 0...n {
                            let x = px0 + CGFloat(r) * step
                            ctx.stroke(seg(x, yB, x, yB + (r % 4 == 0 ? 8 : 4)), with: .color(th.ink), lineWidth: 1)
                        }
                        // stepped line
                        var p = Path()
                        let ds = sc.deltas
                        for r in 0..<n {
                            let xl = px0 + CGFloat(r) * step, xr = xl + step
                            if r == 0 { p.move(to: CGPoint(x: xl, y: Y(ds[r]))) } else { p.addLine(to: CGPoint(x: xl, y: Y(ds[r]))) }
                            p.addLine(to: CGPoint(x: xr, y: Y(ds[r])))
                        }
                        ctx.stroke(p, with: .color(th.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .miter))
                        // threshold
                        ctx.stroke(seg(px0, Y(thr), px1, Y(thr)), with: .color(th.accent), lineWidth: 2)
                        // reversals
                        for r in sc.reversals {
                            let c = CGPoint(x: cx(r), y: Y(ds[r]))
                            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14)), with: .color(th.bg))
                            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4.5, y: c.y - 4.5, width: 9, height: 9)), with: .color(th.ink))
                        }
                    }
                    ForEach([5, 20, 40], id: \.self) { v in
                        cap("\(v)", mono(9.5), size: 9.5, color: th.mute, x: G.x(1), base: Y(Double(v)) + 3.4,
                            width: 60 - 12 + 0, trailing: true)
                    }
                    cap(String(format: "%.1f", thr), mono(9.5, .bold), size: 9.5, color: th.accent,
                        x: G.x(1), base: Y(thr) + 3.4, width: 48, trailing: true)
                    ForEach(0..<n, id: \.self) { r in
                        cap("\(r + 1)", mono(9), size: 9, color: th.mute, x: cx(r) - 15, base: yB + 24, width: 30, centered: true)
                    }
                    label("Round", th, x: G.x(1), base: yB + 24, size: 9)
                }
                ActionRow(th: th, items: [("Copy result", "\u{21E7}\u{2318}C"), ("Save card", "\u{2318}S"),
                                          ("Run again", "\u{21E7}\u{2318}R"), ("New test", "\u{2318}N")], y: 646)
            }
        }
    }
}

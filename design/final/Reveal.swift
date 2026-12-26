import SwiftUI

enum Plate {
    static let x0: CGFloat = G.x(2) + 14       // start registration
    static let x1: CGFloat = G.x(12) + G.col - 44  // end registration
    static let aY: CGFloat = 418               // centre line of row A
    static let bY: CGFloat = 520               // centre line of row B
    static let barH: CGFloat = 46
    static func px(_ p: Double) -> CGFloat { x0 + CGFloat(p) * (x1 - x0) }
}

/// Two rows of multiple exposures, the bracket at the largest gap, and registration marks.
struct PlateCanvas: View {
    let th: Theme
    var body: some View {
        Canvas { ctx, _ in
            let mid = (Plate.aY + Plate.bY) / 2
            // registration marks
            for mx in [Plate.x0, Plate.x1] {
                var r = Path()
                r.move(to: CGPoint(x: mx, y: Plate.aY - 36)); r.addLine(to: CGPoint(x: mx, y: Plate.bY + 36))
                ctx.stroke(r, with: .color(th.hair), lineWidth: 1)
            }
            // track lines
            for (cy, _) in [(Plate.aY, 0), (Plate.bY, 1)] {
                var t = Path()
                t.move(to: CGPoint(x: Plate.x0, y: cy)); t.addLine(to: CGPoint(x: Plate.x1, y: cy))
                ctx.stroke(t, with: .color(th.hair), lineWidth: 0.5)
            }
            // exposures, 14 each at equal time steps
            for (sp, cy, col) in [(springA, Plate.aY, th.amber), (springB, Plate.bY, th.blue)] {
                for t in sampleTimes {
                    let x = Plate.px(sp.p(t))
                    ctx.fill(Path(CGRect(x: x - 2.5, y: cy - Plate.barH / 2, width: 5, height: Plate.barH)), with: .color(col))
                }
            }
            // the instant of largest gap: ghost outline in each row, bracket between the rows
            let ta = gapPeak.t
            let xa = Plate.px(springA.p(ta)), xb = Plate.px(springB.p(ta))
            for (x, cy, col) in [(xa, Plate.aY, th.amber), (xb, Plate.bY, th.blue)] {
                ctx.stroke(Path(CGRect(x: x - 2.5, y: cy - Plate.barH / 2, width: 5, height: Plate.barH)),
                           with: .color(col), lineWidth: 1)
            }
            var guide = Path()
            guide.move(to: CGPoint(x: xa, y: Plate.aY + Plate.barH / 2 + 3)); guide.addLine(to: CGPoint(x: xa, y: mid))
            guide.move(to: CGPoint(x: xb, y: Plate.bY - Plate.barH / 2 - 3)); guide.addLine(to: CGPoint(x: xb, y: mid))
            ctx.stroke(guide, with: .color(th.accent), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            var br = Path()
            br.move(to: CGPoint(x: xa, y: mid)); br.addLine(to: CGPoint(x: xb, y: mid))
            br.move(to: CGPoint(x: xa, y: mid - 7)); br.addLine(to: CGPoint(x: xa, y: mid + 7))
            br.move(to: CGPoint(x: xb, y: mid - 7)); br.addLine(to: CGPoint(x: xb, y: mid + 7))
            ctx.stroke(br, with: .color(th.accent), lineWidth: 2)
        }
        .frame(width: 1200, height: 740)
    }
}

struct RevealScreen: View {
    let th: Theme
    let title: String
    var body: some View {
        let hs: CGFloat = 128
        let xa = Plate.px(springA.p(gapPeak.t)), xb = Plate.px(springB.p(gapPeak.t))
        let mid = (Plate.aY + Plate.bY) / 2
        let headline: Text = Text("\(Text("You can tell").foregroundColor(th.ink))\(Text(".").foregroundColor(th.accent))")
        WindowFrame(th, title: title) {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Result")
                Layer {
                    // verdict
                    cap(headline.font(HN.f("Bold", hs)).tracking(-5), size: hs, x: G.x(1), base: 176,
                        lsb: bearing("Y", "HelveticaNeue-Bold", hs))
                    cap("11 of 12  \u{00B7}  p = 0.003", HN.f("Medium", 24), size: 24, color: th.ink,
                        x: G.x(1), base: 218, tracking: -0.2)
                    // ruled table
                    rect(G.margin, 244, G.width, 2, th.ink)
                    rect(G.margin, 344, G.width, 0.5, th.mute)
                    let cells: [(String, String, String, Int, Int)] = [
                        ("Rounds", "12", "", 1, 2), ("Correct", "11", "", 3, 2), ("P-value", "0.003", "", 5, 2),
                        ("Largest gap", "75", " pt", 7, 3), ("At", "100", " ms", 10, 3)]
                    ForEach(0..<cells.count, id: \.self) { i in
                        let c = cells[i]
                        let cx = G.x(c.3)
                        if i > 0 { rect(cx - 12, 246, 0.5, 98, th.hair) }
                        label(c.0, th, x: cx, base: 268, size: 9.5)
                        cap(Text("\(Text(c.1).font(HN.f("Bold", 58)).foregroundColor(th.ink))\(Text(c.2).font(HN.f("Medium", 20)).foregroundColor(th.mute))").tracking(-1.5),
                            size: 58, x: cx, base: 326, lsb: bearing(c.1, "HelveticaNeue-Bold", 58))
                    }
                    // plate heading
                    label("Exposures", th, x: G.x(1), base: 380, size: 9.5, color: th.ink, bold: true)
                    label("14 steps  \u{00B7}  40 ms apart  \u{00B7}  0 to 520 ms", th, x: G.x(7), base: 380, size: 9.5,
                          width: G.w(6), trailing: true)
                }
                PlateCanvas(th: th)
                Layer {
                    cap("A", HN.f("Bold", 60), size: 60, color: th.amber, x: G.x(1), base: Plate.aY + 21,
                        lsb: bearing("A", "HelveticaNeue-Bold", 60))
                    cap("B", HN.f("Bold", 60), size: 60, color: th.blue, x: G.x(1), base: Plate.bY + 21,
                        lsb: bearing("B", "HelveticaNeue-Bold", 60))
                    cap("75 pt apart at 100 ms", HN.f("Bold", 14), size: 14, color: th.accent,
                        x: max(xa, xb) + 16, base: mid + 5, tracking: 0.1)
                    label("Start", th, x: Plate.x0 + 8, base: Plate.bY + 52, size: 9)
                    label("End", th, x: Plate.x1 - 88, base: Plate.bY + 52, size: 9, width: 80, trailing: true)
                    // specs in mono
                    rect(G.margin, 594, G.width, 0.5, th.mute)
                    ForEach(0..<2, id: \.self) { i in
                        let sx = i == 0 ? G.x(1) : G.x(7)
                        let c = i == 0 ? th.amber : th.blue
                        rect(sx, 611, 8, 8, c)
                        label(i == 0 ? "Spec A" : "Spec B", th, x: sx + 18, base: 619, size: 9.5)
                        cap(i == 0 ? ".spring(response: 0.35, dampingFraction: 0.8)" : ".spring(response: 0.30, dampingFraction: 0.8)",
                            mono(13, .medium), size: 13, color: th.ink, x: sx, base: 645)
                        cap(i == 0 ? "spring, settles in 0.61 s" : "spring, settles in 0.52 s",
                            mono(11), size: 11, color: th.mute, x: sx, base: 664)
                    }
                    // quiet actions
                    rect(G.margin, 682, G.width, 0.5, th.mute)
                    ForEach(0..<3, id: \.self) { i in
                        let names = ["Copy result", "Save card", "Run again"]
                        let keys = ["\u{2318}C", "\u{2318}S", "\u{2318}R"]
                        let ax = G.x(1 + i * 4)
                        cap(names[i], HN.f("Medium", 14), size: 14, color: th.ink, x: ax, base: 709)
                        cap(keys[i], mono(11), size: 11, color: th.mute, x: ax, base: 708, width: G.w(4), trailing: true)
                    }
                }
            }
        }
    }
}

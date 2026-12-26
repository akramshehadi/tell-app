import SwiftUI

struct TellResultData {
    let headline: String
    let motion: Motion
    let correct: Int
    let pText: String
    let outcomes: [Bool]
}

let dataCan = TellResultData(
    headline: "You can tell", motion: motionTell, correct: 11, pText: "0.003",
    outcomes: [true, true, true, true, true, true, false, true, true, true, true, true])
let dataGuess = TellResultData(
    headline: "You were guessing", motion: motionGuess, correct: 6, pText: "0.613",
    outcomes: [true, false, true, false, false, true, false, true, true, false, false, true])

enum Plate {
    static let x0 = Stage.x0                 // START, 0 ms
    static let x1 = Stage.x1                 // END, 520 ms
    static let aY: CGFloat = 334
    static let bY: CGFloat = 438
    static let mid: CGFloat = (aY + bY) / 2
    static func px(_ p: Double) -> CGFloat { x0 + CGFloat(p) * CGFloat(Motion.travel) }
}

/// Two rows of exposures. Each exposure is the stimulus object itself (40 pt, 4 pt radius),
/// outline only, opacity rising 25% to 100%, the last one solid.
struct PlateCanvas: View {
    let th: Theme
    let motion: Motion
    var body: some View {
        let s = Theme.objectSize
        canvas { ctx in
            let times = motion.sampleTimes
            // registration lines and tracks
            for mx in [Plate.x0, Plate.x1] {
                ctx.stroke(seg(mx, Plate.aY - 38, mx, Plate.bY + 38), with: .color(th.faint), lineWidth: 1)
            }
            for cy in [Plate.aY, Plate.bY] {
                ctx.stroke(seg(Plate.x0, cy, Plate.x1, cy), with: .color(th.hair), lineWidth: 1)
            }
            func box(_ x: CGFloat, _ cy: CGFloat) -> Path {
                Path(roundedRect: CGRect(x: x - s / 2, y: cy - s / 2, width: s, height: s), cornerRadius: Theme.objectRadius)
            }
            for (sp, cy, col) in [(motion.a, Plate.aY, th.amber), (motion.b, Plate.bY, th.blue)] {
                for (i, t) in times.enumerated() {
                    let x = Plate.px(sp.p(t))
                    if i == times.count - 1 {
                        ctx.fill(box(x, cy), with: .color(col))
                    } else {
                        let o = 0.25 + 0.75 * Double(i) / 13
                        // paper under each outline so earlier exposures stay legible where they overlap
                        ctx.stroke(box(x, cy), with: .color(col.opacity(o)), lineWidth: 1.5)
                    }
                }
            }
            // the two exposures at the largest gap, dashed, joined by the bracket
            let tp = motion.peak.t
            let xa = Plate.px(motion.a.p(tp)), xb = Plate.px(motion.b.p(tp))
            let dash = StrokeStyle(lineWidth: 1.5, dash: [4, 3])
            ctx.stroke(box(xa, Plate.aY), with: .color(th.amber), style: dash)
            ctx.stroke(box(xb, Plate.bY), with: .color(th.blue), style: dash)
            let top = Plate.aY + s / 2 + 3, bot = Plate.bY - s / 2 - 3
            let drop = StrokeStyle(lineWidth: 1, dash: [2, 2])
            ctx.stroke(seg(xa, top, xa, Plate.mid), with: .color(th.accent), style: drop)
            ctx.stroke(seg(xb, bot, xb, Plate.mid), with: .color(th.accent), style: drop)
            var br = seg(xa, Plate.mid, xb, Plate.mid)
            br.addPath(seg(xa, Plate.mid - 7, xa, Plate.mid + 7))
            br.addPath(seg(xb, Plate.mid - 7, xb, Plate.mid + 7))
            ctx.stroke(br, with: .color(th.accent), lineWidth: 2)
        }
    }
}

/// The ruled table of figures. `cells` are (label, value, unit, column, span).
struct FigureTable: View {
    let th: Theme
    let cells: [(String, String, String, Int, Int)]
    let y: CGFloat
    var body: some View {
        Layer {
            rect(G.margin, y, G.width, 2, th.ink)
            rect(G.margin, y + 82, G.width, 1, th.ink)
            ForEach(0..<cells.count, id: \.self) { i in
                let c = cells[i]
                let cx = G.x(c.3)
                if i > 0 { rect(cx - 12, y + 2, 1, 80, th.hair) }
                label(c.0, th, x: cx, base: y + 24, size: 9.5)
                cap(Text("\(Text(c.1).font(HN.n("Bold", 42)).foregroundColor(th.ink))\(Text(c.2).font(HN.n("Medium", 18)).foregroundColor(th.mute))").tracking(-1.2),
                    size: 42, x: cx, base: y + 66, lsb: bearing(String(c.1.prefix(1)), "HelveticaNeue-Bold", 42))
            }
        }
    }
}

struct RevealScreen: View {
    let th: Theme
    let data: TellResultData
    var title = "Tell \u{2014} Result"

    var body: some View {
        let m = data.motion
        let hs: CGFloat = 112
        let xa = Plate.px(m.a.p(m.peak.t)), xb = Plate.px(m.b.p(m.peak.t))
        let headline: Text = Text("\(Text(data.headline).foregroundColor(th.ink))\(Text(".").foregroundColor(th.accent))")
        let gapNote = "\(Int(m.gapPt.rounded())) pt apart at \(m.atMs) ms"
        WindowFrame(th, title: title) {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Result")
                Layer {
                    cap(headline.font(HN.f("Bold", hs)).tracking(-4.5), size: hs, x: G.x(1), base: 152,
                        lsb: bearing("Y", "HelveticaNeue-Bold", hs))
                }
                FigureTable(th: th, cells: [
                    ("Rounds", "12", "", 1, 2), ("Correct", "\(data.correct)", "", 3, 2), ("P-value", data.pText, "", 5, 2),
                    ("Largest gap", "\(Int(m.gapPt.rounded()))", " pt", 7, 3), ("At", "\(m.atMs)", " ms", 10, 3)], y: 180)

                // the plate
                Layer {
                    label("Exposures", th, x: G.x(1), base: 292, size: 9.5, color: th.ink, bold: true)
                    label("Start", th, x: Plate.x0 - 40, base: 292, size: 9, width: 80, centered: true)
                    label("End", th, x: Plate.x1 - 40, base: 292, size: 9, width: 80, centered: true)
                }
                PlateCanvas(th: th, motion: m)
                Layer {
                    cap("A", HN.f("Bold", 56), size: 56, color: th.amber, x: G.x(1), base: Plate.aY + 20,
                        lsb: bearing("A", "HelveticaNeue-Bold", 56))
                    cap("B", HN.f("Bold", 56), size: 56, color: th.blue, x: G.x(1), base: Plate.bY + 20,
                        lsb: bearing("B", "HelveticaNeue-Bold", 56))
                    cap(gapNote, HN.n("Bold", 14), size: 14, color: th.accent,
                        x: max(xa, xb) + 16, base: Plate.mid + 5, tracking: 0.1)
                    // time scale: 14 equal steps of 40 ms across the same width
                    canvas { ctx in
                        ctx.stroke(seg(Plate.x0, 480, Plate.x1, 480), with: .color(th.ink), lineWidth: 1)
                        for i in 0..<14 {
                            let x = Plate.x0 + CGFloat(i) / 13 * (Plate.x1 - Plate.x0)
                            ctx.stroke(seg(x, 480, x, 485), with: .color(th.ink), lineWidth: 1)
                        }
                    }
                    label("Time, ms", th, x: G.x(1), base: 502, size: 9)
                    ForEach(0..<14, id: \.self) { i in
                        let x = Plate.x0 + CGFloat(i) / 13 * (Plate.x1 - Plate.x0)
                        cap("\(i * 40)", mono(9), size: 9, color: th.mute, x: x - 20, base: 502, width: 40, centered: true)
                    }
                    // specs
                    ForEach(0..<2, id: \.self) { i in
                        let sx = i == 0 ? G.x(1) : G.x(7)
                        let sp = i == 0 ? m.a : m.b
                        rect(sx, 530, 8, 8, i == 0 ? th.amber : th.blue)
                        cap(specText(sp), mono(12, .medium), size: 12, color: th.ink, x: sx + 20, base: 538)
                    }
                    // rounds
                    label("Rounds", th, x: G.x(1), base: 574, size: 9.5, color: th.ink, bold: true)
                    label("Heavy, X identified  \u{00B7}  short, missed", th, x: G.x(7), base: 574, size: 9,
                          width: G.w(6), trailing: true)
                    ForEach(0..<12, id: \.self) { i in
                        let right = data.outcomes[i]
                        rect(G.x(i + 1), right ? 584 : 602, 4, right ? 32 : 14, right ? th.ink : th.accent)
                    }
                }
                ActionRow(th: th, items: [("Copy result", "\u{21E7}\u{2318}C"), ("Save card", "\u{2318}S"),
                                          ("Run again", "\u{21E7}\u{2318}R"), ("Make it harder", "\u{2318}D")], y: 646)
            }
        }
    }
}

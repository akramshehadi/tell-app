import SwiftUI

enum SpecStatus {
    case ok(String)
    case error(String, suggestion: String)
}

/// One spec: the letter, an editable mono field on an underline, and its status line.
struct SpecField: View {
    let th: Theme
    let letter: String
    let letterX: CGFloat
    let code: String
    let status: SpecStatus
    let focused: Bool
    let fieldW: CGFloat

    var body: some View {
        let size: CGFloat = 120
        let fx = letterX + G.pitch
        Layer {
            cap(letter, HN.f("Bold", size), size: size, color: th.ink, x: letterX, base: 186,
                tracking: -2, lsb: bearing(letter, "HelveticaNeue-Bold", size))
            label("Spec \(letter)", th, x: fx, base: 107)
            cap(code, mono(14, .medium), size: 14, color: th.ink, x: fx, base: 138)
            rect(fx, 148, fieldW, focused ? 2 : 1, focused ? th.accent : th.ink)
            if focused {
                // caret
                rect(fx + textWidth(code, nsMono(14, .medium)) + 1, 124, 2, 18, th.accent)
            }
            switch status {
            case .ok(let s):
                rect(fx, 179, 7, 7, th.ink)
                cap(s, mono(12), size: 12, color: th.ink, x: fx + 17, base: 186)
            case .error(let msg, let suggestion):
                frameRect(fx, 161, 7, 7, th.ink, 1)
                cap(msg, mono(12, .semibold), size: 12, color: th.ink, x: fx + 17, base: 168)
                cap(Text("\(Text("Try ").foregroundColor(th.mute))\(Text(suggestion).foregroundColor(th.ink).underline())")
                        .font(mono(12)),
                    size: 12, x: fx + 17, base: 186)
            }
        }
    }
}

/// Settles in, overshoots: the app's own parse summary.
func summary(_ s: Spring) -> String {
    String(format: "spring, settles in %.2f s, overshoots %.1f%%", s.settle, s.overshoot * 100)
}

/// One shared plot across the full width: A solid, B dashed, both ink, a vermilion bracket where they are furthest apart.
struct BenchPlot: View {
    let th: Theme
    let a: Spring
    let b: Spring?
    let yT: CGFloat, yB: CGFloat
    let gapNote: String
    var note: String? = nil

    var body: some View {
        let tMax = 0.68, pMax = 1.14
        let x0 = G.margin, x1 = G.right
        let X: (Double) -> CGFloat = { t in x0 + CGFloat(t / tMax) * (x1 - x0) }
        let Y: (Double) -> CGFloat = { p in yB - CGFloat(p / pMax) * (yB - yT) }
        let motion = b.map { Motion(a: a, b: $0) }
        ZStack(alignment: .topLeading) {
            canvas { ctx in
                // 100 ms grid
                for ms in stride(from: 0, through: 600, by: 100) {
                    let x = X(Double(ms) / 1000)
                    ctx.stroke(seg(x, yT, x, yB), with: .color(th.hair), lineWidth: 1)
                    ctx.stroke(seg(x, yB, x, yB + 5), with: .color(th.ink), lineWidth: 1)
                }
                // the finish line, progress 1
                ctx.stroke(seg(x0, Y(1), x1, Y(1)), with: .color(th.ink.opacity(0.38)),
                           style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                // the axis, progress 0
                ctx.stroke(seg(x0, yB, x1, yB), with: .color(th.ink), lineWidth: 1)
                func curve(_ s: Spring) -> Path {
                    var p = Path()
                    let n = 220
                    for i in 0...n {
                        let t = tMax * Double(i) / Double(n)
                        let q = CGPoint(x: X(t), y: Y(s.p(t)))
                        if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
                    }
                    return p
                }
                if let b = b {
                    ctx.stroke(curve(b), with: .color(th.ink),
                               style: StrokeStyle(lineWidth: 2, lineJoin: .round, dash: [7, 5]))
                }
                ctx.stroke(curve(a), with: .color(th.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                // vermilion bracket at the largest gap
                if let m = motion {
                    let t = m.peak.t
                    let gx = X(t)
                    let ya = Y(m.a.p(t)), yb = Y(m.b.p(t))
                    ctx.stroke(seg(gx, ya + 1, gx, yB), with: .color(th.accent),
                               style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    var br = seg(gx, ya, gx, yb)
                    br.addPath(seg(gx - 6, ya, gx + 6, ya))
                    br.addPath(seg(gx - 6, yb, gx + 6, yb))
                    ctx.stroke(br, with: .color(th.accent), lineWidth: 2)
                }
            }
            Layer {
                ForEach(0..<7, id: \.self) { i in
                    let ms = i * 100
                    let x = X(Double(ms) / 1000)
                    let txt = ms == 600 ? "600 ms" : "\(ms)"
                    if i == 0 {
                        cap(txt, mono(9.5), size: 9.5, color: th.mute, x: x, base: yB + 20)
                    } else {
                        cap(txt, mono(9.5), size: 9.5, color: th.mute, x: x - 30, base: yB + 20,
                            width: 60, centered: true)
                    }
                }
                cap("1.0", mono(9.5), size: 9.5, color: th.mute, x: x1 - 40, base: Y(1) - 6, width: 40, trailing: true)
                if let m = motion {
                    cap(gapNote, HN.n("Bold", 13), size: 13, color: th.accent,
                        x: X(m.peak.t) + 14, base: yB - 34)
                }
                if let n = note {
                    cap(n, mono(11), size: 11, color: th.faint, x: G.x(8), base: yT + 40)
                }
            }
        }
    }
}

struct ChoiceTab: View {
    let th: Theme
    let title: String, sub: String
    let selected: Bool
    let x: CGFloat, y: CGFloat, w: CGFloat
    var body: some View {
        Layer {
            rect(x, y, w, selected ? 4 : 1, selected ? th.ink : th.hair)
            cap(title, HN.f("Bold", 32), size: 32, color: selected ? th.ink : th.mute,
                x: x, base: y + 40, tracking: -0.7, lsb: bearing(title, "HelveticaNeue-Bold", 32))
            cap(sub, mono(11), size: 11, color: th.mute, x: x, base: y + 60)
        }
    }
}

struct BenchScreen: View {
    let th: Theme
    var error = false

    var body: some View {
        let fA = ".spring(response: 0.35, dampingFraction: 0.8)"
        let fB = error ? "cubic-bezier(0.4, 0, 0.2)" : ".spring(response: 0.30, dampingFraction: 0.8)"
        let m = motionTell
        let note = String(format: "%.1f%% of the travel at %d ms", m.gapPct, m.atMs)
        WindowFrame(th, title: "Tell \u{2014} Bench") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Bench")
                SpecField(th: th, letter: "A", letterX: G.x(1), code: fA,
                          status: .ok(summary(m.a)), focused: !error, fieldW: G.w(5))
                SpecField(th: th, letter: "B", letterX: G.x(7), code: fB,
                          status: error
                              ? .error("cubic-bezier needs four numbers.", suggestion: "cubic-bezier(0.4, 0, 0.2, 1) 300ms")
                              : .ok(summary(m.b)),
                          focused: error, fieldW: G.w(5))

                // shared plot
                Layer {
                    rect(G.margin, 210, G.width, 1, th.ink)
                    label("Both motions", th, x: G.x(1), base: 232, size: 10, color: th.ink, bold: true)
                    label("Progress against time", th, x: G.x(3), base: 232, size: 10)
                    // legend
                    canvas { ctx in
                        ctx.stroke(seg(1003, 228, 1039, 228), with: .color(th.ink), lineWidth: 2)
                        ctx.stroke(seg(1099, 228, 1135, 228), with: .color(error ? th.faint : th.ink),
                                   style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                    }
                    label("A", th, x: 1047, base: 232, size: 10, color: th.ink, bold: true)
                    label("B", th, x: 1143, base: 232, size: 10, color: error ? th.faint : th.ink, bold: true)
                }
                BenchPlot(th: th, a: m.a, b: error ? nil : m.b, yT: 244, yB: 388,
                          gapNote: note,
                          note: error ? "B is drawn once it parses." : nil)

                // choices
                Layer {
                    label("What moves", th, x: G.x(1), base: 442)
                    label("Test", th, x: G.x(7), base: 442)
                }
                ChoiceTab(th: th, title: "Slide", sub: "offset", selected: true, x: G.x(1), y: 454, w: G.w(2))
                ChoiceTab(th: th, title: "Sheet", sub: "present", selected: false, x: G.x(3), y: 454, w: G.w(2))
                ChoiceTab(th: th, title: "Scale", sub: "grow", selected: false, x: G.x(5), y: 454, w: G.w(2))
                ChoiceTab(th: th, title: "Tell", sub: "12 rounds, X drawn at random", selected: true, x: G.x(7), y: 454, w: G.w(3))
                ChoiceTab(th: th, title: "Limit", sub: "finds your threshold", selected: false, x: G.x(10), y: 454, w: G.w(3))

                // sentence and Begin
                Layer {
                    rect(G.margin, 534, G.width, 2, th.ink)
                    cap(withX("You will see A, B and an unlabelled X.", th).font(HN.f("Medium", 32)).tracking(-0.5),
                        size: 32, x: G.x(1), base: 588)
                    cap(withX("Say which one X was.", th).font(HN.f("Medium", 32)).tracking(-0.5),
                        size: 32, x: G.x(1), base: 630)
                    if error {
                        frameRect(G.x(9), 565, G.w(4), 65, th.faint, 2)
                        cap("Begin", HN.f("Bold", 30), size: 30, color: th.faint, x: G.x(9) + 22, base: 604, tracking: -0.6)
                        cap("RETURN  \u{21A9}", mono(11, .medium), size: 11, color: th.faint,
                            x: G.x(9), base: 602, width: G.w(4) - 22, trailing: true)
                        cap("Spec B does not parse.", mono(11), size: 11, color: th.mute,
                            x: G.x(9) - 24 - 240, base: 630, width: 240, trailing: true)
                    } else {
                        rect(G.x(9), 565, G.w(4), 65, th.accent)
                        cap("Begin", HN.f("Bold", 30), size: 30, color: th.onAccent, x: G.x(9) + 22, base: 604, tracking: -0.6)
                        cap("RETURN  \u{21A9}", mono(11, .medium), size: 11, color: th.onAccent,
                            x: G.x(9), base: 602, width: G.w(4) - 22, trailing: true)
                    }
                    cap("Springs and curves are evaluated with Apple\u{2019}s own Spring and UnitCurve types.",
                        mono(10.5), size: 10.5, color: th.mute, x: G.x(1), base: 712)
                }
            }
        }
    }
}

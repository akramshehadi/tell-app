import SwiftUI

struct CurvePreview: View {
    let th: Theme
    let spring: Spring
    let w: CGFloat, h: CGFloat
    var body: some View {
        Canvas { ctx, size in
            let tMax = 0.68, pMax = 1.14
            func pt(_ t: Double, _ p: Double) -> CGPoint {
                CGPoint(x: t / tMax * size.width, y: size.height - p / pMax * size.height)
            }
            var zero = Path(); zero.move(to: pt(0, 0)); zero.addLine(to: pt(tMax, 0))
            ctx.stroke(zero, with: .color(th.hair), lineWidth: 1)
            var one = Path(); one.move(to: pt(0, 1)); one.addLine(to: pt(tMax, 1))
            ctx.stroke(one, with: .color(th.hair), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            var curve = Path()
            let n = 160
            for i in 0...n {
                let t = tMax * Double(i) / Double(n)
                let q = pt(t, spring.p(t))
                if i == 0 { curve.move(to: q) } else { curve.addLine(to: q) }
            }
            ctx.stroke(curve, with: .color(th.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            let s = spring.settle
            var tick = Path(); tick.move(to: pt(s, 0)); tick.addLine(to: pt(s, 1))
            ctx.stroke(tick, with: .color(th.mute), style: StrokeStyle(lineWidth: 1, dash: [1, 2]))
            let d = pt(s, 1)
            ctx.fill(Path(ellipseIn: CGRect(x: d.x - 3, y: d.y - 3, width: 6, height: 6)), with: .color(th.ink))
        }
        .frame(width: w, height: h)
    }
}

struct SpecCell: View {
    let th: Theme
    let letter: String
    let code: String
    let parsed: String
    let spring: Spring
    let x0: CGFloat   // left edge of the cell
    var body: some View {
        let size: CGFloat = 236
        let fx = x0 + G.pitch * 2
        Layer {
            cap(letter, HN.f("Bold", size), size: size, color: th.ink, x: x0, base: 266,
                tracking: -4, lsb: bearing(letter, "HelveticaNeue-Bold", size))
            label("Spec \(letter)", th, x: fx, base: 95)
            cap(code, mono(12.5, .medium), size: 12.5, color: th.ink, x: fx, base: 134)
            rect(fx, 146, G.w(4), 2, th.ink)
            rect(fx, 167, 7, 7, th.ink)
            cap(parsed, mono(12), size: 12, color: th.ink, x: fx + 17, base: 175)
            CurvePreview(th: th, spring: spring, w: G.w(4), h: 72).offset(x: fx, y: 194)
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
            rect(x, y, w, selected ? 5 : 1, selected ? th.accent : th.hair)
            cap(title, HN.f("Bold", 36), size: 36, color: selected ? th.ink : th.faint,
                x: x, base: y + 62, tracking: -0.8, lsb: bearing(title, "HelveticaNeue-Bold", 36))
            cap(sub, mono(11), size: 11, color: selected ? th.mute : th.faint, x: x, base: y + 88)
        }
    }
}

struct BenchScreen: View {
    let th: Theme
    var body: some View {
        let sentence: Text = {
            func t(_ s: String, _ c: Color) -> Text { Text(s).foregroundColor(c) }
            return Text("\(t("You will see A, B and an unlabelled ", th.ink))\(t("X", th.accent))\(t(".", th.ink))")
        }()
        let line2: Text = Text("\(Text("Say which one ").foregroundColor(th.ink))\(Text("X").foregroundColor(th.accent))\(Text(" was.").foregroundColor(th.ink))")
        WindowFrame(th, title: "Tell \u{2014} Bench") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Bench")
                SpecCell(th: th, letter: "A", code: ".spring(response: 0.35, dampingFraction: 0.8)",
                         parsed: "spring, settles in 0.61 s", spring: springA, x0: G.x(1))
                SpecCell(th: th, letter: "B", code: ".spring(response: 0.30, dampingFraction: 0.8)",
                         parsed: "spring, settles in 0.52 s", spring: springB, x0: G.x(7))
                Layer {
                    rect(G.margin, 318, G.width, 1, th.hair)
                    label("What moves", th, x: G.x(1), base: 345)
                    label("Test", th, x: G.x(7), base: 345)
                }
                ChoiceTab(th: th, title: "Slide", sub: "offset", selected: true, x: G.x(1), y: 362, w: G.w(2))
                ChoiceTab(th: th, title: "Sheet", sub: "present", selected: false, x: G.x(3), y: 362, w: G.w(2))
                ChoiceTab(th: th, title: "Scale", sub: "grow", selected: false, x: G.x(5), y: 362, w: G.w(2))
                ChoiceTab(th: th, title: "Tell", sub: "12 rounds, X drawn at random", selected: true, x: G.x(7), y: 362, w: G.w(3))
                ChoiceTab(th: th, title: "Limit", sub: "finds your threshold", selected: false, x: G.x(10), y: 362, w: G.w(3))
                Layer {
                    rect(G.margin, 508, G.width, 2, th.ink)
                    cap(sentence.font(HN.f("Medium", 34)).tracking(-0.5), size: 34, x: G.x(1), base: 582)
                    cap(line2.font(HN.f("Medium", 34)).tracking(-0.5), size: 34, x: G.x(1), base: 626)
                    rect(G.x(9), 558, G.w(4), 68, th.accent)
                    cap("Begin", HN.f("Bold", 32), size: 32, color: th.onAccent, x: G.x(9) + 22, base: 603, tracking: -0.6)
                    cap("RETURN  \u{21A9}", mono(11, .medium), size: 11, color: th.onAccent.opacity(0.9),
                        x: G.x(9), base: 598, width: G.w(4) - 22, trailing: true)
                    cap("Springs and curves are evaluated with Apple\u{2019}s own Spring and UnitCurve types.",
                        mono(10.5), size: 10.5, color: th.mute, x: G.x(1), base: 702)
                }
            }
        }
    }
}

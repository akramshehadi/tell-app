import SwiftUI

// MARK: - 1. Bench

struct CurvePreview: View {
    @Environment(\.theme) var t
    let spring: SpringCurve
    let settle: Double
    let settleLabel: String
    static let W: CGFloat = 292
    static let H: CGFloat = 84
    var body: some View {
        Canvas { ctx, size in
            let span = 0.70
            let baseY: CGFloat = 64
            func x(_ s: Double) -> CGFloat { CGFloat(s / span) * (size.width - 1) }
            func y(_ v: Double) -> CGFloat { baseY - CGFloat(v) * 52 }
            var base = Path(); base.move(to: CGPoint(x: 0, y: baseY)); base.addLine(to: CGPoint(x: size.width, y: baseY))
            ctx.stroke(base, with: .color(t.ink.opacity(0.30)), lineWidth: 0.5)
            var one = Path(); one.move(to: CGPoint(x: 0, y: y(1))); one.addLine(to: CGPoint(x: size.width, y: y(1)))
            ctx.stroke(one, with: .color(t.ink.opacity(0.28)), style: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
            var c = Path()
            for i in 0...160 {
                let s = span * Double(i) / 160
                let p = CGPoint(x: x(s), y: y(spring.progress(s)))
                if i == 0 { c.move(to: p) } else { c.addLine(to: p) }
            }
            ctx.stroke(c, with: .color(t.ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
            // settle marker
            var m = Path(); m.move(to: CGPoint(x: x(settle), y: baseY)); m.addLine(to: CGPoint(x: x(settle), y: baseY + 5))
            ctx.stroke(m, with: .color(t.ink.opacity(0.7)), lineWidth: 0.75)
            ctx.draw(Text(settleLabel).font(.mono(10)).tracking(0.4).foregroundColor(t.ink2),
                     at: CGPoint(x: x(settle), y: baseY + 17), anchor: .center)
            ctx.draw(Text("0").font(.mono(10)).foregroundColor(t.ink3), at: CGPoint(x: 0, y: baseY + 17), anchor: .leading)
        }
        .frame(width: Self.W, height: Self.H)
    }
}

struct SpecRow: View {
    @Environment(\.theme) var t
    let letter: String
    let response: String
    let spring: SpringCurve
    let settle: Double
    let settleLabel: String
    let focused: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text(letter)
                .font(.system(size: 52, weight: .thin))
                .foregroundColor(t.ink)
                .frame(width: 56, height: 52, alignment: .leading)
            // spec field
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(focused ? t.ink.opacity(0.55) : t.ink.opacity(0.30), lineWidth: focused ? 1 : 0.75)
                (Text(".spring(response: ").foregroundColor(t.ink2)
                 + Text(response).foregroundColor(t.ink)
                 + Text(", dampingFraction: ").foregroundColor(t.ink2)
                 + Text("0.8").foregroundColor(t.ink)
                 + Text(")").foregroundColor(t.ink2))
                    .font(.mono(15))
                    .padding(.leading, 18)
            }
            .frame(width: 668, height: 52)
            .offset(x: 72)
            // parse readout
            HStack(spacing: 9) {
                Circle().fill(t.ink.opacity(0.85)).frame(width: 5, height: 5)
                Text("Parsed")
                    .font(.sans(11, .medium)).tracking(1.4).foregroundColor(t.ink2)
                Text("spring, settles in \(settleLabel)")
                    .font(.mono(11.5)).tracking(0.3).foregroundColor(t.ink3)
            }
            .offset(x: 72, y: 68)
            CurvePreview(spring: spring, settle: settle, settleLabel: settleLabel)
                .offset(x: 764)
        }
        .frame(width: 1056, height: 84, alignment: .topLeading)
    }
}

struct Glyph: View {
    @Environment(\.theme) var t
    enum Kind { case slide, sheet, scale }
    let kind: Kind
    let selected: Bool
    var body: some View {
        Canvas { ctx, size in
            let c = selected ? t.ink : t.ink2
            let lw: CGFloat = 1.2
            switch kind {
            case .slide:
                ctx.stroke(RoundedRectangle(cornerRadius: 3, style: .continuous).path(in: CGRect(x: 1, y: 5, width: 10, height: 10)), with: .color(c), lineWidth: lw)
                var p = Path(); p.move(to: CGPoint(x: 15, y: 10)); p.addLine(to: CGPoint(x: 29, y: 10))
                p.move(to: CGPoint(x: 25, y: 6)); p.addLine(to: CGPoint(x: 29, y: 10)); p.addLine(to: CGPoint(x: 25, y: 14))
                ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
            case .sheet:
                ctx.stroke(RoundedRectangle(cornerRadius: 3, style: .continuous).path(in: CGRect(x: 3, y: 1, width: 24, height: 18)), with: .color(c.opacity(0.55)), lineWidth: lw)
                var p = Path(); p.addRoundedRect(in: CGRect(x: 7, y: 8, width: 16, height: 11), cornerSize: CGSize(width: 2, height: 2))
                ctx.stroke(p, with: .color(c), lineWidth: lw)
            case .scale:
                ctx.stroke(RoundedRectangle(cornerRadius: 3, style: .continuous).path(in: CGRect(x: 9, y: 1, width: 18, height: 18)), with: .color(c.opacity(0.55)), style: StrokeStyle(lineWidth: lw, dash: [2, 2.5]))
                ctx.stroke(RoundedRectangle(cornerRadius: 2, style: .continuous).path(in: CGRect(x: 14, y: 6, width: 8, height: 8)), with: .color(c), lineWidth: lw)
            }
        }
        .frame(width: 30, height: 20)
    }
}

struct ChoiceCell<G: View>: View {
    @Environment(\.theme) var t
    let title: String
    let sub: String
    let selected: Bool
    let width: CGFloat
    @ViewBuilder var glyph: () -> G
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(selected ? t.ink.opacity(0.85) : t.hair, lineWidth: selected ? 1 : 0.75)
            glyph().offset(x: 16, y: 16)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.sans(15, selected ? .medium : .regular)).foregroundColor(selected ? t.ink : t.ink2)
                Text(sub).font(.sans(11)).tracking(0.3).foregroundColor(t.ink3)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(16)
            if selected {
                Circle().fill(t.ink).frame(width: 5, height: 5).offset(x: width - 21, y: 16)
            }
        }
        .frame(width: width, height: 100)
    }
}

struct BenchScreen: View {
    @Environment(\.theme) var t
    var body: some View {
        ZStack(alignment: .topLeading) {
            Header(right: "PLATE 12 · SET-UP")
            SpecRow(letter: "A", response: "0.35", spring: Motion.a, settle: 0.61, settleLabel: "0.61 s", focused: true)
                .offset(x: 72, y: 104)
            SpecRow(letter: "B", response: "0.30", spring: Motion.b, settle: 0.52, settleLabel: "0.52 s", focused: false)
                .offset(x: 72, y: 232)

            // What moves
            Cap(text: "What moves").offset(x: 144, y: 386)
            HStack(spacing: 13) {
                ChoiceCell(title: "Slide", sub: "moves across", selected: true, width: 214) { Glyph(kind: .slide, selected: true) }
                ChoiceCell(title: "Sheet", sub: "rises from below", selected: false, width: 214) { Glyph(kind: .sheet, selected: false) }
                ChoiceCell(title: "Scale", sub: "grows in place", selected: false, width: 214) { Glyph(kind: .scale, selected: false) }
            }
            .offset(x: 144, y: 412)

            // Test
            Cap(text: "Test").offset(x: 836, y: 386)
            HStack(spacing: 12) {
                ChoiceCell(title: "Tell", sub: "12 rounds", selected: true, width: 140) {
                    Text("12").font(.mono(20, .light)).foregroundColor(t.ink).frame(width: 30, height: 20, alignment: .leading)
                }
                ChoiceCell(title: "Limit", sub: "find a threshold", selected: false, width: 140) {
                    Text("Δ").font(.sans(20, .light)).foregroundColor(t.ink2).frame(width: 30, height: 20, alignment: .leading)
                }
            }
            .offset(x: 836, y: 412)

            // Footer
            Hairline().offset(x: 72, y: 590)
            Text("You will see A, B and an unlabelled X. Say which one X was.")
                .font(.serif(22))
                .foregroundColor(t.ink)
                .frame(width: 760, height: 44, alignment: .leading)
                .offset(x: 72, y: 618)
            HStack(spacing: 14) {
                Keycap(label: "return")
                Text("Begin")
                    .font(.sans(15, .medium)).tracking(0.8)
                    .foregroundColor(t.bg)
                    .frame(width: 140, height: 44)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(t.silver))
            }
            .frame(width: 320, height: 44, alignment: .trailing)
            .offset(x: 808, y: 618)
        }
    }
}

// MARK: - 2. Test

struct TestScreen: View {
    @Environment(\.theme) var t

    func playControl(_ letter: String, caption: String, key: String, active: Bool) -> some View {
        HStack(alignment: .center, spacing: 22) {
            Text(letter)
                .font(.system(size: 76, weight: .thin))
                .foregroundColor(active ? t.ink : t.ink.opacity(0.5))
                .frame(width: 64, height: 84, alignment: .leading)
            VStack(alignment: .leading, spacing: 10) {
                Cap(text: caption, color: active ? t.ink2 : t.ink3)
                Keycap(label: key)
            }
            .overlay(alignment: .bottomLeading) {
                if active { Text("just played").font(.mono(10.5)).tracking(0.6).foregroundColor(t.ink3).fixedSize().offset(y: 22) }
            }
        }
        .frame(width: 330, alignment: .leading)
    }

    func answer(_ title: String, key: String, keyFirst: Bool) -> some View {
        HStack(spacing: 14) {
            if keyFirst { Keycap(label: key) }
            Text(title).font(.sans(17)).tracking(0.8).foregroundColor(t.ink)
            if !keyFirst { Keycap(label: key) }
        }
        .frame(width: 508, height: 64)
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(t.ink.opacity(0.40), lineWidth: 0.75))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Header(right: "PLATE 12")

            // Stage: the object at rest at its end position, a hairline rule under the track.
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(t.silver)
                .frame(width: 128, height: 96)
                .offset(x: 1072 - 128, y: 190)
            Canvas { ctx, size in
                var rule = Path(); rule.move(to: CGPoint(x: 0, y: 0.5)); rule.addLine(to: CGPoint(x: 1056, y: 0.5))
                ctx.stroke(rule, with: .color(t.ink.opacity(0.34)), lineWidth: 0.5)
                var ticks = Path()
                var i = 0
                var x: CGFloat = 0
                while x <= 1056 {
                    let major = i % 5 == 0
                    ticks.move(to: CGPoint(x: x, y: 0.5)); ticks.addLine(to: CGPoint(x: x, y: major ? 9 : 4))
                    i += 1; x += 12
                }
                ctx.stroke(ticks, with: .color(t.ink.opacity(0.24)), lineWidth: 0.5)
                // start and end of travel
                for ex in [CGFloat(56), CGFloat(1000)] {
                    var m = Path(); m.move(to: CGPoint(x: ex, y: -10)); m.addLine(to: CGPoint(x: ex, y: 14))
                    ctx.stroke(m, with: .color(t.ink.opacity(0.62)), lineWidth: 0.75)
                }
            }
            .frame(width: 1056, height: 16)
            .offset(x: 72, y: 304)

            // Play controls
            Rectangle().fill(t.ink).frame(width: 28, height: 1.5).offset(x: 72 + 2 * 352, y: 414)
            HStack(spacing: 22) {
                playControl("A", caption: "Play A", key: "A", active: false)
                playControl("B", caption: "Play B", key: "B", active: false)
                playControl("X", caption: "Play X", key: "Space", active: true)
            }
            .offset(x: 72, y: 430)

            // Answers
            HStack(spacing: 40) {
                answer("X is A", key: "←", keyFirst: true)
                answer("X is B", key: "→", keyFirst: false)
            }
            .offset(x: 72, y: 548)

            // Progress: 12 marks, 4 done. Done marks are identical; none says right or wrong.
            HStack(spacing: 8) {
                ForEach(0..<12, id: \.self) { i in
                    ZStack {
                        if i < 4 {
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous).fill(t.ink.opacity(0.82))
                        } else if i == 4 {
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous).stroke(t.ink, lineWidth: 1)
                        } else {
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous).stroke(t.ink.opacity(0.24), lineWidth: 0.75)
                        }
                    }
                    .frame(width: 22, height: 11)
                }
            }
            .offset(x: 72, y: 658)
            Text("ROUND 5 OF 12")
                .font(.mono(11, .medium)).tracking(2.2).foregroundColor(t.ink3)
                .frame(width: 400, height: 14, alignment: .trailing)
                .offset(x: 728, y: 657)
        }
    }
}

// MARK: - 3 and 4. Reveal

struct RevealScreen: View {
    @Environment(\.theme) var t

    func action(_ title: String, key: String) -> some View {
        HStack(spacing: 14) {
            Text(title).font(.sans(14)).tracking(0.6).foregroundColor(t.ink)
            Keycap(label: key)
        }
        .padding(.horizontal, 16)
        .frame(height: 38)
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(t.ink.opacity(0.34), lineWidth: 0.75))
    }

    func specBlock(_ letter: String, _ col: Color, _ response: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 10) {
                Text(letter).font(.mono(12, .semibold)).foregroundColor(col)
                Cap(text: "Spring", size: 10, tracking: 2.2)
            }
            Text(".spring(response: \(response), dampingFraction: 0.8)")
                .font(.mono(13.5)).foregroundColor(t.ink2)
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Header(right: "PLATE 12")

            Text("You can tell.")
                .font(.serif(66))
                .tracking(-1.2)
                .foregroundColor(t.ink)
                .frame(width: 1056, height: 80, alignment: .leading)
                .offset(x: 72, y: 76)
            Text("11 of 12 · p = 0.003")
                .font(.mono(17)).tracking(0.8)
                .foregroundColor(t.ink2)
                .offset(x: 74, y: 166)

            PlateView().offset(x: 72, y: 218)

            Hairline().offset(x: 72, y: 500)
            Text("14 EXPOSURES PER MOTION · 40 MS APART · SLIDE")
                .font(.mono(10)).tracking(1.8).foregroundColor(t.ink3)
                .frame(width: 1056, height: 12, alignment: .trailing)
                .offset(x: 72, y: 512)

            HStack(alignment: .top, spacing: 0) {
                specBlock("A", t.amber, "0.35").frame(width: 528, alignment: .leading)
                specBlock("B", t.blue, "0.30").frame(width: 528, alignment: .leading)
            }
            .offset(x: 72, y: 552)

            HStack(spacing: 12) {
                action("Copy result", key: "⌘C")
                action("Save card", key: "⌘S")
                action("Run again", key: "⌘R")
            }
            .offset(x: 72, y: 648)
        }
    }
}

import SwiftUI
import AppKit

// MARK: - Colour

extension Color {
    init(hex: UInt32, _ a: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: a)
    }
}

let braunOrange = Color(hex: 0xE8501C)
let amber = Color(hex: 0xE59A0C)
let blue = Color(hex: 0x2F6DB5)

// MARK: - Theme

struct Theme {
    let dark: Bool
    let panel: Color
    let ink: Color
    let ink2: Color
    let ink3: Color
    let hair: Color
    let edgeLight: Color
    let stage: Color
    let innerShadow: Double
    let keyTop: Color
    let keyBot: Color
    let keyWall: Color
    let keyLine: Color
    let keyHi: Color
    let keyLo: Color
    let keyPressed: Color
    let lampOff: Color
    let lampLit: Color
    let drop: Color
    let windowLine: Color
    let tape: Color
    let tapeShadow: Color
    let slot: Color

    static let night = Theme(
        dark: true,
        panel: Color(hex: 0x1B1B1A),
        ink: Color(hex: 0xECE9E1),
        ink2: Color(hex: 0xECE9E1, 0.62),
        ink3: Color(hex: 0xECE9E1, 0.38),
        hair: Color.black.opacity(0.6),
        edgeLight: Color.white.opacity(0.075),
        stage: Color(hex: 0x0D0D0C),
        innerShadow: 0.85,
        keyTop: Color(hex: 0x2F2F2D),
        keyBot: Color(hex: 0x262624),
        keyWall: Color(hex: 0x0F0F0E),
        keyLine: Color.black.opacity(0.65),
        keyHi: Color.white.opacity(0.17),
        keyLo: Color.black.opacity(0.45),
        keyPressed: Color(hex: 0x131312),
        lampOff: Color(hex: 0x0E0E0D),
        lampLit: Color(hex: 0xF1EEE5),
        drop: Color.black.opacity(0.55),
        windowLine: Color.white.opacity(0.09),
        tape: Color(hex: 0xFAF9F5),
        tapeShadow: Color.black.opacity(0.55),
        slot: Color(hex: 0x060606))

    static let day = Theme(
        dark: false,
        panel: Color(hex: 0xE8E5DE),
        ink: Color(hex: 0x1D1C1A),
        ink2: Color(hex: 0x1D1C1A, 0.62),
        ink3: Color(hex: 0x1D1C1A, 0.40),
        hair: Color.black.opacity(0.17),
        edgeLight: Color.white.opacity(0.8),
        stage: Color(hex: 0xD3D0C7),
        innerShadow: 0.30,
        keyTop: Color(hex: 0xF4F2EC),
        keyBot: Color(hex: 0xE6E3DB),
        keyWall: Color(hex: 0xBDB9AE),
        keyLine: Color.black.opacity(0.24),
        keyHi: Color.white.opacity(0.95),
        keyLo: Color.black.opacity(0.14),
        keyPressed: Color(hex: 0xD6D3CA),
        lampOff: Color(hex: 0xCBC8BF),
        lampLit: Color(hex: 0x1D1C1A),
        drop: Color.black.opacity(0.24),
        windowLine: Color.black.opacity(0.18),
        tape: Color(hex: 0xFDFCF8),
        tapeShadow: Color.black.opacity(0.26),
        slot: Color(hex: 0x2A2926))
}

// MARK: - Type

func hn(_ size: CGFloat, _ weight: String = "Medium") -> Font {
    let name = weight == "Regular" ? "HelveticaNeue" : "HelveticaNeue-\(weight)"
    return .custom(name, size: size)
}

func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}

extension View {
    func at(_ x: CGFloat, _ y: CGFloat, w: CGFloat? = nil, h: CGFloat? = nil,
            a: Alignment = .topLeading) -> some View {
        self.frame(width: w, height: h, alignment: a).offset(x: x, y: y)
    }
}

// MARK: - Spring maths

struct SpringSpec {
    let response: Double
    let damping: Double
    func p(_ t: Double) -> Double {
        let w = 2 * Double.pi / response
        let wd = w * (1 - damping * damping).squareRoot()
        return 1 - exp(-damping * w * t) * (cos(wd * t) + (damping * w / wd) * sin(wd * t))
    }
    var settle: Double {
        var last = 0.0
        var t = 0.0
        while t < 3 {
            if abs(1 - p(t)) > 0.001 { last = t }
            t += 0.001
        }
        return last
    }
}

let specA = SpringSpec(response: 0.35, damping: 0.8)
let specB = SpringSpec(response: 0.30, damping: 0.8)
let sampleStep = 0.52 / 13.0
let gapTime = 0.100
let travel: Double = 75.0 / (specB.p(gapTime) - specA.p(gapTime))

// MARK: - Primitives

struct Recess<S: InsettableShape>: View {
    let t: Theme
    let shape: S
    var fill: Color
    var depth: Double = 1

    var body: some View {
        ZStack {
            shape.fill(t.edgeLight).offset(y: 1)
            shape.fill(fill)
            ZStack {
                shape.stroke(Color.black.opacity(t.innerShadow * depth), lineWidth: 10)
                    .blur(radius: 5)
                    .offset(y: 4)
            }
            .mask(shape)
            shape.strokeBorder(Color.black.opacity(t.dark ? 0.75 : 0.22), lineWidth: 0.75)
        }
    }
}

struct Groove: View {
    let t: Theme
    var body: some View {
        ZStack(alignment: .top) {
            Rectangle().fill(t.edgeLight).frame(height: 1).offset(y: 1)
            Rectangle().fill(t.hair).frame(height: 1)
        }
    }
}

struct GroupLabel: View {
    let t: Theme
    let text: String
    let width: CGFloat
    var body: some View {
        HStack(spacing: 12) {
            Text(text).font(hn(11)).tracking(0.9).foregroundColor(t.ink2)
            Groove(t: t).frame(height: 2)
        }
        .frame(width: width, height: 14, alignment: .leading)
    }
}

struct Lamp: View {
    let t: Theme
    var lit: Bool
    var d: CGFloat = 10
    var color: Color? = nil
    var body: some View {
        ZStack {
            if lit {
                Circle().fill(color ?? t.lampLit)
                Circle().strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(color == nil ? 0.0 : 0.45), .clear],
                                   startPoint: .top, endPoint: .center), lineWidth: 1)
                Circle().strokeBorder(Color.black.opacity(0.3), lineWidth: 0.75)
            } else {
                Recess(t: t, shape: Circle(), fill: t.lampOff, depth: 1.3)
            }
        }
        .frame(width: d, height: d)
    }
}

struct MicroCap<C: View>: View {
    let color: Color
    var w: CGFloat = 18
    let content: C
    init(color: Color, w: CGFloat = 18, @ViewBuilder _ c: () -> C) {
        self.color = color; self.w = w; self.content = c()
    }
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                .strokeBorder(color, lineWidth: 0.8)
            content
        }
        .frame(width: w, height: 17)
    }
}

struct Key<C: View>: View {
    let t: Theme
    let w: CGFloat
    let h: CGFloat
    var r: CGFloat = 10
    var pressed = false
    var top: Color? = nil
    var bot: Color? = nil
    var hi: Color? = nil
    let content: C

    init(_ t: Theme, w: CGFloat, h: CGFloat, r: CGFloat = 10, pressed: Bool = false,
         top: Color? = nil, bot: Color? = nil, hi: Color? = nil,
         @ViewBuilder content: () -> C) {
        self.t = t; self.w = w; self.h = h; self.r = r; self.pressed = pressed
        self.top = top; self.bot = bot; self.hi = hi
        self.content = content()
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        ZStack(alignment: .topLeading) {
            if pressed {
                Recess(t: t, shape: shape, fill: t.keyPressed, depth: 1)
                    .frame(width: w, height: h)
                content.frame(width: w, height: h, alignment: .topLeading).offset(y: 1)
            } else {
                shape.fill(t.keyWall).frame(width: w, height: h).offset(y: 3)
                shape.strokeBorder(t.keyLine, lineWidth: 0.75).frame(width: w, height: h).offset(y: 3)
                ZStack(alignment: .topLeading) {
                    shape.fill(LinearGradient(colors: [top ?? t.keyTop, bot ?? t.keyBot],
                                              startPoint: .top, endPoint: .bottom))
                    shape.strokeBorder(t.keyLine, lineWidth: 0.75)
                    shape.inset(by: 0.75).strokeBorder(
                        LinearGradient(stops: [
                            .init(color: hi ?? t.keyHi, location: 0),
                            .init(color: .clear, location: 0.16),
                            .init(color: .clear, location: 0.80),
                            .init(color: t.keyLo, location: 1)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                    content.frame(width: w, height: h, alignment: .topLeading)
                }
                .frame(width: w, height: h)
            }
        }
        .frame(width: w, height: h + 3, alignment: .topLeading)
        .shadow(color: pressed ? .clear : t.drop, radius: 3, x: 0, y: 3)
    }
}

struct RulerView: View {
    let t: Theme
    let length: CGFloat
    let step: CGFloat
    let midEvery: Int
    let majorEvery: Int
    let labelEvery: Int
    let label: (Int) -> String
    var up = true

    var body: some View {
        Canvas { ctx, size in
            let n = Int((length / step).rounded())
            let base: CGFloat = up ? 15 : 22
            var line = Path()
            line.move(to: CGPoint(x: 0, y: base))
            line.addLine(to: CGPoint(x: length, y: base))
            ctx.stroke(line, with: .color(t.ink3), lineWidth: 0.75)
            for i in 0...n {
                let x = CGFloat(i) * step
                let isMajor = i % majorEvery == 0
                let isMid = i % midEvery == 0
                let len: CGFloat = isMajor ? 11 : (isMid ? 7 : 4)
                var p = Path()
                p.move(to: CGPoint(x: x, y: base))
                p.addLine(to: CGPoint(x: x, y: up ? base - len : base + len))
                ctx.stroke(p, with: .color(isMajor ? t.ink2 : t.ink3), lineWidth: isMajor ? 1 : 0.75)
                if i % labelEvery == 0 {
                    let txt = ctx.resolve(Text(label(i)).font(mono(9.5, .medium)).foregroundColor(t.ink2))
                    let anchor: UnitPoint = i == 0 ? .leading : (i == n ? .trailing : .center)
                    ctx.draw(txt, at: CGPoint(x: x, y: up ? base + 12 : base - 13), anchor: anchor)
                }
            }
        }
        .frame(width: length, height: 32)
    }
}

struct Grain: View {
    let t: Theme
    var body: some View {
        Canvas { ctx, size in
            var s: UInt64 = 0x9E3779B97F4A7C15
            func next() -> Double {
                s ^= s << 13; s ^= s >> 7; s ^= s << 17
                return Double(s % 100000) / 100000.0
            }
            let c = t.dark ? Color.white.opacity(0.022) : Color.black.opacity(0.022)
            for _ in 0..<9000 {
                let x = next() * size.width
                let y = next() * size.height
                ctx.fill(Path(CGRect(x: x, y: y, width: 1, height: 1)), with: .color(c))
            }
        }
        .allowsHitTesting(false)
    }
}

struct TitleBar: View {
    let t: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            t.panel
            Rectangle().fill(t.edgeLight).frame(height: 1).offset(y: 40)
            Rectangle().fill(t.hair).frame(height: 1).offset(y: 39)
            ForEach(0..<3, id: \.self) { i in
                let cols: [UInt32] = [0xFF5F57, 0xFEBC2E, 0x28C840]
                Circle().fill(Color(hex: cols[i]))
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.18), lineWidth: 0.5))
                    .frame(width: 12, height: 12)
                    .offset(x: 14 + CGFloat(i) * 20, y: 14)
            }
            Text("tell").font(hn(13)).tracking(0.4).foregroundColor(t.ink2)
                .at(0, 12, w: 1200, h: 16, a: .center)
        }
        .frame(width: 1200, height: 40, alignment: .topLeading)
    }
}

struct Window<Content: View>: View {
    let t: Theme
    let rounded: Bool
    let content: Content
    init(_ t: Theme, rounded: Bool = true, @ViewBuilder _ c: () -> Content) {
        self.t = t; self.rounded = rounded; self.content = c()
    }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: rounded ? 12 : 0, style: .continuous)
        ZStack(alignment: .topLeading) {
            t.panel
            Grain(t: t)
            content
            TitleBar(t: t)
        }
        .frame(width: 1200, height: 780, alignment: .topLeading)
        .clipShape(shape)
        .overlay(shape.strokeBorder(t.windowLine, lineWidth: 1))
    }
}

// MARK: - Screen 1: bench

struct CurvePreview: View {
    let t: Theme
    let s: SpringSpec
    var body: some View {
        Canvas { ctx, size in
            let W: CGFloat = 500
            let tMax = 0.6
            func X(_ tt: Double) -> CGFloat { CGFloat(tt / tMax) * W }
            func Y(_ v: Double) -> CGFloat { 62 - CGFloat(v) * 52 }

            var one = Path()
            one.move(to: CGPoint(x: 0, y: Y(1)))
            one.addLine(to: CGPoint(x: W, y: Y(1)))
            ctx.stroke(one, with: .color(t.ink3), style: StrokeStyle(lineWidth: 0.75, dash: [2, 3]))

            var axis = Path()
            axis.move(to: CGPoint(x: 0, y: 70))
            axis.addLine(to: CGPoint(x: W, y: 70))
            ctx.stroke(axis, with: .color(t.ink3), lineWidth: 0.75)

            for i in 0...30 {
                let x = X(Double(i) * 0.02)
                let major = i % 5 == 0
                var p = Path()
                p.move(to: CGPoint(x: x, y: 70))
                p.addLine(to: CGPoint(x: x, y: 70 + (major ? 7 : 3.5)))
                ctx.stroke(p, with: .color(major ? t.ink2 : t.ink3), lineWidth: 0.75)
            }
            for i in 0...6 {
                let s = i == 0 ? "0" : (i == 6 ? "0.6 s" : String(format: "%.1f", Double(i) * 0.1))
                let txt = ctx.resolve(Text(s).font(mono(9.5, .medium)).foregroundColor(t.ink3))
                let anchor: UnitPoint = i == 0 ? .topLeading : (i == 6 ? .topTrailing : .top)
                ctx.draw(txt, at: CGPoint(x: X(Double(i) * 0.1), y: 83), anchor: anchor)
            }

            let ts = self.s.settle
            var sv = Path()
            sv.move(to: CGPoint(x: X(ts), y: Y(self.s.p(ts))))
            sv.addLine(to: CGPoint(x: X(ts), y: 70))
            ctx.stroke(sv, with: .color(t.ink3), style: StrokeStyle(lineWidth: 0.75, dash: [1.5, 2.5]))

            var c = Path()
            let n = 240
            for i in 0...n {
                let tt = Double(i) / Double(n) * tMax
                let pt = CGPoint(x: X(tt), y: Y(self.s.p(tt)))
                if i == 0 { c.move(to: pt) } else { c.addLine(to: pt) }
            }
            ctx.stroke(c, with: .color(t.ink), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))

            let dot = CGRect(x: X(ts) - 2.5, y: Y(self.s.p(ts)) - 2.5, width: 5, height: 5)
            ctx.fill(Path(ellipseIn: dot), with: .color(t.ink))
        }
        .frame(width: 500, height: 100)
    }
}

struct FieldView: View {
    let t: Theme
    let tag: String
    let code: String
    let s: SpringSpec
    let focused: Bool
    var body: some View {
        ZStack(alignment: .topLeading) {
            Recess(t: t, shape: RoundedRectangle(cornerRadius: 14, style: .continuous), fill: t.stage)
                .frame(width: 552, height: 308)
            Text(tag).font(hn(40)).foregroundColor(t.ink).at(26, 14)
            MicroCap(color: t.ink3, w: 46) {
                Text("spring").font(hn(9.5)).tracking(0.4).foregroundColor(t.ink3)
            }.at(480, 28)
            HStack(spacing: 2) {
                Text(code).font(mono(15.5, .medium)).foregroundColor(t.ink)
                if focused { Rectangle().fill(t.ink).frame(width: 1.5, height: 20) }
            }.at(26, 84)
            Groove(t: t).frame(width: 500, height: 2).at(26, 124)
            Lamp(t: t, lit: true, d: 8).at(26, 145)
            Text(String(format: "spring, settles in %.2f s", s.settle))
                .font(hn(13)).foregroundColor(t.ink).at(44, 140)
            Text(String(format: "response %.2f s   damping %.2f", s.response, s.damping))
                .font(mono(11)).foregroundColor(t.ink3)
                .frame(width: 500, alignment: .trailing).at(26, 142)
            CurvePreview(t: t, s: s).at(26, 180)
        }
        .frame(width: 552, height: 308, alignment: .topLeading)
    }
}

struct SelectKey: View {
    let t: Theme
    let w: CGFloat
    let title: String
    var sub: String? = nil
    let selected: Bool
    var body: some View {
        Key(t, w: w, h: 64, r: 10, pressed: selected) {
            ZStack(alignment: .topLeading) {
                Lamp(t: t, lit: selected, d: 10).at(20, 27)
                Text(title).font(hn(17)).foregroundColor(selected ? t.ink : t.ink2).at(44, 21)
                if let sub = sub {
                    Text(sub).font(mono(11)).foregroundColor(t.ink3)
                        .frame(width: w - 40, alignment: .trailing).at(0, 27)
                }
            }
        }
    }
}

struct BenchScreen: View {
    let t: Theme
    var rounded = true
    var body: some View {
        Window(t, rounded: rounded) {
            ZStack(alignment: .topLeading) {
                GroupLabel(t: t, text: "motions", width: 1136).at(32, 58)
                FieldView(t: t, tag: "A", code: ".spring(response: 0.35, dampingFraction: 0.8)", s: specA, focused: true)
                    .at(32, 84)
                FieldView(t: t, tag: "B", code: ".spring(response: 0.30, dampingFraction: 0.8)", s: specB, focused: false)
                    .at(616, 84)

                GroupLabel(t: t, text: "what moves", width: 552).at(32, 424)
                GroupLabel(t: t, text: "test", width: 552).at(616, 424)

                SelectKey(t: t, w: 176, title: "slide", selected: true).at(32, 448)
                SelectKey(t: t, w: 176, title: "sheet", selected: false).at(220, 448)
                SelectKey(t: t, w: 176, title: "scale", selected: false).at(408, 448)

                SelectKey(t: t, w: 270, title: "tell", sub: "12 rounds", selected: true).at(616, 448)
                SelectKey(t: t, w: 270, title: "limit", sub: "finds a threshold", selected: false).at(898, 448)

                Groove(t: t).frame(width: 1136, height: 2).at(32, 552)

                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("You will see ").font(hn(27, "Light"))
                    Text("A").font(hn(27, "Medium"))
                    Text(", ").font(hn(27, "Light"))
                    Text("B").font(hn(27, "Medium"))
                    Text(" and an unlabelled ").font(hn(27, "Light"))
                    Text("X").font(hn(27, "Medium"))
                    Text(".").font(hn(27, "Light"))
                }
                .foregroundColor(t.ink).at(32, 590)
                Text("Say which one X was.").font(hn(27, "Light")).foregroundColor(t.ink2).at(32, 628)
                Text("program   slide  ·  tell  ·  12 rounds").font(mono(11)).foregroundColor(t.ink3)
                    .at(32, 690)

                Key(t, w: 220, h: 128, r: 12,
                    top: Color(hex: 0xEF5A26), bot: Color(hex: 0xE24A16), hi: Color.white.opacity(0.4)) {
                    ZStack(alignment: .topLeading) {
                        Text("begin").font(hn(30)).tracking(0.3).foregroundColor(Color(hex: 0x1B0F0A))
                            .at(0, 46, w: 220, h: 36, a: .center)
                        MicroCap(color: Color(hex: 0x1B0F0A, 0.7), w: 50) {
                            HStack(spacing: 3) {
                                Image(systemName: "return").font(.system(size: 8.5, weight: .semibold))
                                Text("return").font(hn(8.5))
                            }.foregroundColor(Color(hex: 0x1B0F0A, 0.7))
                        }.at(220 - 50 - 14, 14)
                    }
                }.at(948, 574)
            }
        }
    }
}

// MARK: - Screen 2: test

struct PlayKey: View {
    let t: Theme
    let letter: String
    let hint: String
    var capW: CGFloat = 18
    var lit = false
    var body: some View {
        Key(t, w: 128, h: 128, r: 12) {
            ZStack(alignment: .topLeading) {
                Lamp(t: t, lit: lit, d: 9, color: lit ? braunOrange : nil).at(16, 17)
                MicroCap(color: t.ink3, w: capW) {
                    Text(hint).font(mono(9.5, .medium)).foregroundColor(t.ink3)
                }.at(128 - capW - 14, 14)
                Text(letter).font(hn(54)).foregroundColor(t.ink).at(0, 34, w: 128, h: 60, a: .center)
                Text("play \(letter.lowercased())").font(hn(11)).tracking(0.5).foregroundColor(t.ink2)
                    .at(0, 100, w: 128, h: 14, a: .center)
            }
        }
    }
}

struct AnswerKey: View {
    let t: Theme
    let title: String
    let arrow: String
    var body: some View {
        Key(t, w: 320, h: 128, r: 12) {
            ZStack(alignment: .topLeading) {
                MicroCap(color: t.ink3, w: 18) {
                    Image(systemName: arrow).font(.system(size: 8.5, weight: .semibold)).foregroundColor(t.ink3)
                }.at(320 - 18 - 14, 14)
                Text(title).font(hn(30)).tracking(0.2).foregroundColor(t.ink)
                    .at(0, 44, w: 320, h: 36, a: .center)
                Text(arrow == "arrow.left" ? "answer · left arrow" : "answer · right arrow")
                    .font(hn(11)).tracking(0.5).foregroundColor(t.ink2)
                    .at(0, 100, w: 320, h: 14, a: .center)
            }
        }
    }
}

struct TestScreen: View {
    let t: Theme
    var rounded = true
    var body: some View {
        Window(t, rounded: rounded) {
            ZStack(alignment: .topLeading) {
                // stage
                ZStack(alignment: .topLeading) {
                    Recess(t: t, shape: RoundedRectangle(cornerRadius: 14, style: .continuous), fill: t.stage)
                        .frame(width: 1136, height: 384)
                    let startX: CGFloat = (1136 - CGFloat(travel)) / 2
                    let endX = startX + CGFloat(travel)
                    // track
                    Rectangle().fill(t.ink.opacity(0.14)).frame(width: CGFloat(travel), height: 1)
                        .at(startX, 164)
                    Rectangle().fill(t.ink.opacity(0.3)).frame(width: 1, height: 44).at(startX, 142)
                    Rectangle().fill(t.ink.opacity(0.3)).frame(width: 1, height: 44).at(endX, 142)
                    // moving object at rest
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(t.ink)
                        .frame(width: 56, height: 56)
                        .shadow(color: Color.black.opacity(0.5), radius: 4, x: 0, y: 3)
                        .at(endX - 28, 137)
                    RulerView(t: t, length: 1000, step: 4, midEvery: 5, majorEvery: 25, labelEvery: 50,
                              label: { i in i == 500 ? "1000 ms" : "\(i * 2)" })
                        .at(68, 322)
                }
                .at(32, 56)

                GroupLabel(t: t, text: "play", width: 416).at(32, 470)
                GroupLabel(t: t, text: "answer", width: 656).at(512, 470)

                PlayKey(t: t, letter: "A", hint: "a").at(32, 494)
                PlayKey(t: t, letter: "B", hint: "b").at(176, 494)
                PlayKey(t: t, letter: "X", hint: "space", capW: 42, lit: true).at(320, 494)

                AnswerKey(t: t, title: "x is a", arrow: "arrow.left").at(512, 494)
                AnswerKey(t: t, title: "x is b", arrow: "arrow.right").at(848, 494)

                Groove(t: t).frame(width: 1136, height: 2).at(32, 664)
                HStack(spacing: 14) {
                    ForEach(0..<12, id: \.self) { i in Lamp(t: t, lit: i < 4, d: 10) }
                }.at(32, 696)
                Text("round 5 of 12").font(hn(12)).tracking(0.5).foregroundColor(t.ink2).at(326, 694)
            }
        }
    }
}

// MARK: - Screens 3 and 4: reveal

struct TapeShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tooth: CGFloat = 9
        let depth: CGFloat = 5
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - depth))
        var x = r.maxX
        let n = Int(r.width / tooth)
        for _ in 0..<n {
            p.addLine(to: CGPoint(x: x - tooth / 2, y: r.maxY))
            p.addLine(to: CGPoint(x: x - tooth, y: r.maxY - depth))
            x -= tooth
        }
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - depth))
        p.closeSubpath()
        return p
    }
}

struct PlateCanvas: View {
    let ink: Color
    var body: some View {
        Canvas { ctx, size in
            let x0: CGFloat = 150
            let T = CGFloat(travel)
            let laneA: CGFloat = 96
            let laneB: CGFloat = 188
            let half: CGFloat = 14
            let inkSoft = ink.opacity(0.5)

            // chart paper grid
            var grid = Path()
            var gx = x0
            while gx <= x0 + 780 {
                grid.move(to: CGPoint(x: gx, y: 36)); grid.addLine(to: CGPoint(x: gx, y: 232))
                gx += 20
            }
            ctx.stroke(grid, with: .color(ink.opacity(0.055)), lineWidth: 0.5)
            var gridM = Path()
            gx = x0
            while gx <= x0 + 780 {
                gridM.move(to: CGPoint(x: gx, y: 36)); gridM.addLine(to: CGPoint(x: gx, y: 232))
                gx += 100
            }
            ctx.stroke(gridM, with: .color(ink.opacity(0.11)), lineWidth: 0.6)

            // ruler in points, hanging from its baseline
            var base = Path()
            base.move(to: CGPoint(x: x0, y: 36)); base.addLine(to: CGPoint(x: x0 + 780, y: 36))
            ctx.stroke(base, with: .color(inkSoft), lineWidth: 0.75)
            for i in 0...78 {
                let x = x0 + CGFloat(i) * 10
                let major = i % 10 == 0
                let len: CGFloat = major ? 11 : (i % 5 == 0 ? 7 : 4)
                var p = Path()
                p.move(to: CGPoint(x: x, y: 36)); p.addLine(to: CGPoint(x: x, y: 36 + len))
                ctx.stroke(p, with: .color(major ? ink.opacity(0.85) : inkSoft), lineWidth: major ? 1 : 0.7)
                if major {
                    let tx = ctx.resolve(Text("\(i * 10)").font(mono(9.5, .medium)).foregroundColor(ink.opacity(0.7)))
                    ctx.draw(tx, at: CGPoint(x: x, y: 22), anchor: .center)
                }
            }
            let unit = ctx.resolve(Text("pt").font(mono(9.5, .medium)).foregroundColor(ink.opacity(0.7)))
            ctx.draw(unit, at: CGPoint(x: 44, y: 22), anchor: .leading)

            // lanes
            let lanes: [(CGFloat, SpringSpec, Color, String)] = [
                (laneA, specA, amber, "a"), (laneB, specB, blue, "b")]
            for (ly, spec, col, name) in lanes {
                var tr = Path()
                tr.move(to: CGPoint(x: x0, y: ly)); tr.addLine(to: CGPoint(x: x0 + T, y: ly))
                ctx.stroke(tr, with: .color(ink.opacity(0.3)), lineWidth: 0.75)
                for ex in [x0, x0 + T] {
                    var e = Path()
                    e.move(to: CGPoint(x: ex, y: ly - 22)); e.addLine(to: CGPoint(x: ex, y: ly + 22))
                    ctx.stroke(e, with: .color(ink.opacity(0.3)), lineWidth: 0.75)
                }
                // label
                ctx.fill(Path(CGRect(x: 44, y: ly - 5, width: 10, height: 10)), with: .color(col))
                let lb = ctx.resolve(Text(name).font(hn(17)).foregroundColor(ink))
                ctx.draw(lb, at: CGPoint(x: 62, y: ly), anchor: .leading)
                // exposures
                for i in 0..<14 {
                    let tt = Double(i) * sampleStep
                    let x = x0 + CGFloat(spec.p(tt)) * T
                    let rect = CGRect(x: x - half, y: ly - half, width: half * 2, height: half * 2)
                    let rr = Path(roundedRect: rect, cornerRadius: 3)
                    ctx.fill(rr, with: .color(col.opacity(i == 13 ? 0.9 : 0.15)))
                    ctx.stroke(rr, with: .color(col), lineWidth: 1)
                }
            }

            // largest gap at 100 ms
            let xa = x0 + CGFloat(specA.p(gapTime)) * T
            let xb = x0 + CGFloat(specB.p(gapTime)) * T
            for (ly, x) in [(laneA, xa), (laneB, xb)] {
                let reg = Path(roundedRect: CGRect(x: x - half - 3, y: ly - half - 3, width: 2 * half + 6, height: 2 * half + 6), cornerRadius: 4)
                ctx.stroke(reg, with: .color(ink), style: StrokeStyle(lineWidth: 0.8, dash: [2, 2]))
            }
            let by: CGFloat = 142
            var br = Path()
            br.move(to: CGPoint(x: xa, y: laneA + half + 3)); br.addLine(to: CGPoint(x: xa, y: by + 6))
            br.move(to: CGPoint(x: xb, y: laneB - half - 3)); br.addLine(to: CGPoint(x: xb, y: by - 6))
            br.move(to: CGPoint(x: xa, y: by)); br.addLine(to: CGPoint(x: xb, y: by))
            ctx.stroke(br, with: .color(ink), lineWidth: 1.1)
            let gap = Int((travel * (specB.p(gapTime) - specA.p(gapTime))).rounded())
            let lbl1 = ctx.resolve(Text("\(gap) pt").font(mono(12.5, .bold)).foregroundColor(ink))
            let lbl2 = ctx.resolve(Text(" apart at \(Int(gapTime * 1000)) ms").font(mono(12.5, .regular)).foregroundColor(ink))
            ctx.draw(lbl1, at: CGPoint(x: xb + 14, y: by), anchor: .leading)
            ctx.draw(lbl2, at: CGPoint(x: xb + 14 + lbl1.measure(in: CGSize(width: 400, height: 40)).width, y: by), anchor: .leading)

            // time legend under lane b
            for k in 0..<6 {
                let tt = Double(k) * 0.04
                let x = x0 + CGFloat(specB.p(tt)) * T
                var tk = Path()
                tk.move(to: CGPoint(x: x, y: laneB + half + 5)); tk.addLine(to: CGPoint(x: x, y: laneB + half + 10))
                ctx.stroke(tk, with: .color(inkSoft), lineWidth: 0.75)
                if k == 4 { continue }
                let s = k == 5 ? "200 ms" : "\(k * 40)"
                let tx = ctx.resolve(Text(s).font(mono(9.5, .medium)).foregroundColor(ink.opacity(0.7)))
                ctx.draw(tx, at: CGPoint(x: x, y: laneB + half + 20), anchor: k == 5 ? .trailing : (k == 0 ? .leading : .center))
            }
        }
        .frame(width: 1060, height: 250)
    }
}

struct TapeView: View {
    let t: Theme
    var body: some View {
        let ink = Color(hex: 0x141412)
        ZStack(alignment: .topLeading) {
            TapeShape().fill(t.tape)
                .shadow(color: t.tapeShadow, radius: 12, x: 0, y: 7)
            TapeShape().stroke(Color.black.opacity(0.10), lineWidth: 0.75)

            Text("tell  t-1    slide · tell test · 12 rounds")
                .font(mono(10.5, .medium)).tracking(0.9).foregroundColor(ink.opacity(0.55)).at(44, 30)
            Text("26 dec 2026   14:07")
                .font(mono(10.5, .medium)).tracking(0.9).foregroundColor(ink.opacity(0.55))
                .at(0, 30, w: 1060 - 44, a: .topTrailing)

            Text("You can tell.").font(hn(72)).tracking(-1.6).foregroundColor(ink).at(40, 56)
            Text("11 of 12 · p = 0.003").font(mono(25, .medium)).foregroundColor(ink).at(44, 150)

            // specs as code
            ForEach(0..<2, id: \.self) { i in
                let col = i == 0 ? amber : blue
                let name = i == 0 ? "a" : "b"
                let code = i == 0 ? ".spring(response: 0.35, dampingFraction: 0.8)"
                                  : ".spring(response: 0.30, dampingFraction: 0.8)"
                let y: CGFloat = 70 + CGFloat(i) * 56
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(col).frame(width: 10, height: 10).at(0, 5)
                    Text(name).font(hn(15)).foregroundColor(ink).at(20, 0)
                    Text(code).font(mono(12.5, .medium)).foregroundColor(ink).at(0, 24)
                }.at(610, y)
            }

            // perforation
            Path { p in
                p.move(to: CGPoint(x: 44, y: 192)); p.addLine(to: CGPoint(x: 1060 - 44, y: 192))
            }.stroke(ink.opacity(0.4), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [0.5, 4]))

            PlateCanvas(ink: ink).at(0, 204)

            Path { p in
                p.move(to: CGPoint(x: 44, y: 462)); p.addLine(to: CGPoint(x: 1060 - 44, y: 462))
            }.stroke(ink.opacity(0.4), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [0.5, 4]))
            Text("14 exposures per motion, one every 40 ms  ·  a above, b below  ·  spacing shows speed")
                .font(mono(10, .medium)).tracking(0.3).foregroundColor(ink.opacity(0.55)).at(44, 474)

            // shadow cast by the slot lip
            LinearGradient(colors: [Color.black.opacity(0.32), .clear], startPoint: .top, endPoint: .bottom)
                .frame(width: 1060, height: 16)
        }
        .frame(width: 1060, height: 512, alignment: .topLeading)
    }
}

struct ActionKey: View {
    let t: Theme
    let title: String
    let hint: String
    var lit = false
    var body: some View {
        Key(t, w: 156, h: 58, r: 10) {
            ZStack(alignment: .topLeading) {
                if lit { Lamp(t: t, lit: true, d: 8, color: braunOrange).at(16, 25) }
                Text(title).font(hn(15)).foregroundColor(t.ink).at(lit ? 34 : 0, 19, w: lit ? 110 : 156, h: 20, a: lit ? .leading : .center)
                Text(hint).font(mono(9)).foregroundColor(t.ink3).at(0, 5, w: 156 - 12, a: .topTrailing)
            }
        }
    }
}

struct RevealScreen: View {
    let t: Theme
    var rounded = true
    var body: some View {
        Window(t, rounded: rounded) {
            ZStack(alignment: .topLeading) {
                Recess(t: t, shape: RoundedRectangle(cornerRadius: 8, style: .continuous), fill: t.slot, depth: 1.6)
                    .frame(width: 1120, height: 16).at(40, 55)
                TapeView(t: t).at(70, 64)

                HStack(spacing: 14) {
                    ForEach(0..<12, id: \.self) { i in Lamp(t: t, lit: i != 6, d: 10) }
                }.at(70, 650)
                Text("11 of 12 answers matched x").font(hn(12)).tracking(0.5).foregroundColor(t.ink2).at(70, 676)

                ActionKey(t: t, title: "copy result", hint: "⌘c").at(660, 634)
                ActionKey(t: t, title: "save card", hint: "⌘s").at(830, 634)
                ActionKey(t: t, title: "run again", hint: "⌘r", lit: true).at(1000, 634)
            }
        }
    }
}

// MARK: - Output

@MainActor
func renderImage<V: View>(_ view: V) -> CGImage {
    let r = ImageRenderer(content: view)
    r.scale = 2
    return r.cgImage!
}

func writePNG(_ img: CGImage, _ path: String) {
    let rep = NSBitmapImageRep(cgImage: img)
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: path))
}

struct Main {
    @MainActor
    static func run() {
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "out"
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

        var maxGap = 0.0, maxT = 0.0
        var tt = 0.0
        while tt <= 0.52 {
            let g = specB.p(tt) - specA.p(tt)
            if g > maxGap { maxGap = g; maxT = tt }
            tt += 0.001
        }
        print(String(format: "travel %.1f pt, gap at 100 ms %.1f pt, max gap %.1f pt at %.0f ms",
                     travel, travel * (specB.p(0.1) - specA.p(0.1)), travel * maxGap, maxT * 1000))
        print(String(format: "settle A %.3f s, B %.3f s", specA.settle, specB.settle))

        writePNG(renderImage(BenchScreen(t: .night)), "\(out)/1-bench-dark.png")
        writePNG(renderImage(TestScreen(t: .night)), "\(out)/2-test-dark.png")
        writePNG(renderImage(RevealScreen(t: .night)), "\(out)/3-reveal-dark.png")
        writePNG(renderImage(RevealScreen(t: .day)), "\(out)/4-reveal-light.png")

        // contact sheet: 2 x 2, each cell 1200 x 780 px, square corners so the cells tile cleanly
        let cells: [CGImage] = [
            renderImage(BenchScreen(t: .night, rounded: false)),
            renderImage(TestScreen(t: .night, rounded: false)),
            renderImage(RevealScreen(t: .night, rounded: false)),
            renderImage(RevealScreen(t: .day, rounded: false))]
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: 2400, height: 1560, bitsPerComponent: 8, bytesPerRow: 0,
                            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .high
        ctx.setFillColor(CGColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 2400, height: 1560))
        for (i, img) in cells.enumerated() {
            let col = i % 2, row = i / 2
            let rect = CGRect(x: col * 1200, y: 1560 - (row + 1) * 780, width: 1200, height: 780)
            ctx.draw(img, in: rect)
        }
        writePNG(ctx.makeImage()!, "\(out)/sheet.png")
        print("done")
    }
}

MainActor.assumeIsolated { Main.run() }

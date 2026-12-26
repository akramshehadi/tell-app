import SwiftUI
import AppKit

// MARK: Absolute-position primitives (coordinates are content space, 1200 x 740)

struct Layer<C: View>: View {
    let content: C
    init(@ViewBuilder _ c: () -> C) { content = c() }
    var body: some View {
        ZStack(alignment: .topLeading) { content }
            .frame(width: 1200, height: 740, alignment: .topLeading)
    }
}

func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: Color) -> some View {
    Rectangle().fill(c).frame(width: w, height: h).offset(x: x, y: y)
}
func frameRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: Color, _ lw: CGFloat = 1) -> some View {
    Rectangle().strokeBorder(c, lineWidth: lw).frame(width: w, height: h).offset(x: x, y: y)
}
/// A Canvas that covers the whole content area, for geometry.
func canvas(_ draw: @escaping (GraphicsContext) -> Void) -> some View {
    Canvas { ctx, _ in draw(ctx) }.frame(width: 1200, height: 740)
}
func seg(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> Path {
    var p = Path(); p.move(to: CGPoint(x: x1, y: y1)); p.addLine(to: CGPoint(x: x2, y: y2)); return p
}

/// Text placed by baseline. `base` is the y of the baseline; the view is exactly cap-height tall.
func cap(_ t: Text, size: CGFloat, x: CGFloat, base: CGFloat,
         width: CGFloat? = nil, trailing: Bool = false, lsb: CGFloat = 0, centered: Bool = false) -> some View {
    let ch = size * 0.714
    return t.fixedSize()
        .alignmentGuide(.top) { $0[.firstTextBaseline] - ch }
        .alignmentGuide(.bottom) { $0[.firstTextBaseline] }
        .frame(width: width, height: ch, alignment: centered ? .top : (trailing ? .topTrailing : .topLeading))
        .offset(x: x - lsb, y: base - ch)
}
func cap(_ s: String, _ font: Font, size: CGFloat, color: Color, x: CGFloat, base: CGFloat,
         tracking: CGFloat = 0, width: CGFloat? = nil, trailing: Bool = false, lsb: CGFloat = 0, centered: Bool = false) -> some View {
    cap(Text(s).font(font).tracking(tracking).foregroundColor(color),
        size: size, x: x, base: base, width: width, trailing: trailing, lsb: lsb, centered: centered)
}
/// Small caps label, the engraving on the instrument.
func label(_ s: String, _ th: Theme, x: CGFloat, base: CGFloat, size: CGFloat = 10,
           color: Color? = nil, width: CGFloat? = nil, trailing: Bool = false, bold: Bool = false,
           centered: Bool = false) -> some View {
    cap(s.uppercased(), HN.f(bold ? "Bold" : "Medium", size), size: size, color: color ?? th.mute,
        x: x, base: base, tracking: 1.6, width: width, trailing: trailing, centered: centered)
}
/// Text with the letter X in vermilion, everywhere X is the unknown.
func withX(_ s: String, _ th: Theme, _ color: Color? = nil) -> Text {
    var out = Text("")
    for ch in s {
        let c = ch == "X" ? th.accent : (color ?? th.ink)
        out = Text("\(out)\(Text(String(ch)).foregroundColor(c))")
    }
    return out
}

/// Keycap hint: 1 pt outline at 3 pt radius, mono label.
func keycap(_ s: String, _ th: Theme, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat = 24,
            color: Color? = nil, size: CGFloat = 11) -> some View {
    Layer {
        RoundedRectangle(cornerRadius: Theme.keycapRadius, style: .continuous)
            .strokeBorder(color ?? th.mute, lineWidth: 1)
            .frame(width: w, height: h).offset(x: x, y: y)
        cap(s, mono(size, .medium), size: size, color: color ?? th.ink,
            x: x, base: y + h / 2 + size * 0.357, width: w, centered: true)
    }
}

// MARK: Window chrome

struct WindowFrame<Content: View>: View {
    let th: Theme
    let title: String
    let content: Content
    init(_ th: Theme, title: String, @ViewBuilder _ c: () -> Content) {
        self.th = th; self.title = title; content = c()
    }
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                th.bg
                HStack(spacing: 8) {
                    Circle().fill(Color(hex: 0xFF5F57)).frame(width: 12, height: 12)
                    Circle().fill(Color(hex: 0xFEBC2E)).frame(width: 12, height: 12)
                    Circle().fill(Color(hex: 0x28C840)).frame(width: 12, height: 12)
                    Spacer()
                }.padding(.leading, 19)
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(th.mute)
            }
            .frame(width: 1200, height: 40)
            .overlay(alignment: .bottom) { Rectangle().fill(th.hair).frame(height: 0.5) }
            content.frame(width: 1200, height: 740)
        }
        .frame(width: 1200, height: 780)
        .background(th.bg)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous)
            .strokeBorder(th.ink.opacity(0.22), lineWidth: 1))
    }
}

/// Running head shared by all screens: heavy rule, then TELL / section / echo of the settings.
struct Header: View {
    let th: Theme
    let section: String
    var echo: String = "Slide  \u{00B7}  Tell  \u{00B7}  12 rounds"
    var body: some View {
        Layer {
            rect(G.margin, 26, G.width, 2, th.ink)
            label("Tell", th, x: G.x(1), base: 49, size: 11, color: th.ink, bold: true)
            label(section, th, x: G.x(5), base: 49, size: 11, color: th.ink)
            if !echo.isEmpty {
                label(echo, th, x: G.x(8), base: 49, size: 11, width: G.w(5), trailing: true)
            }
        }
    }
}

/// Ruled row of actions, each with its shortcut. `items` are (name, shortcut).
struct ActionRow: View {
    let th: Theme
    let items: [(String, String)]
    let y: CGFloat          // top rule
    var body: some View {
        let span = 12 / items.count
        Layer {
            rect(G.margin, y, G.width, 1, th.ink)
            rect(G.margin, y + 48, G.width, 1, th.ink)
            ForEach(0..<items.count, id: \.self) { i in
                let cx = G.x(1 + i * span)
                if i > 0 { rect(cx - 12, y + 1, 1, 47, th.hair) }
                cap(items[i].0, HN.f("Medium", 15), size: 15, color: th.ink, x: cx, base: y + 30)
                cap(items[i].1, mono(14), size: 14, color: th.mute, x: cx, base: y + 30,
                    width: G.w(span) - 0, trailing: true)
            }
        }
    }
}

// MARK: Spring maths

struct Spring {
    let response: Double, z: Double
    var w: Double { 2 * .pi / response }
    var wd: Double { w * (1 - z * z).squareRoot() }
    func p(_ t: Double) -> Double {
        1 - exp(-z * w * t) * (cos(wd * t) + (z * w / wd) * sin(wd * t))
    }
    /// Time at which the envelope falls below the settling tolerance.
    var settle: Double { log(1 / (2.6e-4 * (1 - z * z).squareRoot())) / (z * w) }
    var overshoot: Double { exp(-Double.pi * z / (1 - z * z).squareRoot()) }
}

/// Two motions, the window they are sampled over and the instant they are furthest apart.
struct Motion {
    static let window = 0.52
    static let travel = 800.0          // pt, the Slide stimulus
    let a: Spring, b: Spring
    var sampleTimes: [Double] { (0..<14).map { Motion.window * Double($0) / 13 } }
    /// Largest gap in progress, on a 1 ms grid.
    var peak: (t: Double, diff: Double) {
        var best = (t: 0.0, diff: 0.0)
        var ms = 0
        while ms <= 520 {
            let t = Double(ms) / 1000
            let d = abs(b.p(t) - a.p(t))
            if d > best.diff { best = (t, d) }
            ms += 1
        }
        return best
    }
    var gapPt: Double { peak.diff * Motion.travel }
    var atMs: Int { Int((peak.t * 1000).rounded()) }
    var gapPct: Double { peak.diff * 100 }
}
let motionTell = Motion(a: Spring(response: 0.35, z: 0.8), b: Spring(response: 0.30, z: 0.8))
let motionGuess = Motion(a: Spring(response: 0.30, z: 0.8), b: Spring(response: 0.31, z: 0.8))

func specText(_ s: Spring) -> String {
    String(format: ".spring(response: %.2f, dampingFraction: %.1f)", s.response, s.z)
}

// MARK: Output

@MainActor func renderImage<V: View>(_ v: V) -> CGImage {
    let r = ImageRenderer(content: v)
    r.scale = 2
    return r.cgImage!
}
func writePNG(_ img: CGImage, _ path: String) {
    let rep = NSBitmapImageRep(cgImage: img)
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: path))
}

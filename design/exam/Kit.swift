import SwiftUI
import AppKit
import CoreText

// MARK: Colour and theme

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255,
                  opacity: opacity)
    }
}

struct Theme {
    let bg: Color, ink: Color, band: Color
    let accent: Color, onAccent: Color
    let amber: Color, blue: Color
    var mute: Color { ink.opacity(0.62) }
    var faint: Color { ink.opacity(0.30) }
    var hair: Color { ink.opacity(0.26) }

    static let dark = Theme(
        bg: Color(hex: 0x111111), ink: Color(hex: 0xF2F0EA), band: Color(hex: 0x1B1B1A),
        accent: Color(hex: 0xE03A1E), onAccent: Color(hex: 0xFBFAF7),
        amber: Color(hex: 0xF5A31A), blue: Color(hex: 0x5A97FF))
    static let light = Theme(
        bg: Color(hex: 0xFBFAF7), ink: Color(hex: 0x111111), band: Color(hex: 0xFFFFFF),
        accent: Color(hex: 0xE03A1E), onAccent: Color(hex: 0xFBFAF7),
        amber: Color(hex: 0xD98200), blue: Color(hex: 0x1D5FD1))
}

// MARK: 12-column grid (1200 pt wide, 48 margin, 70 column, 24 gutter)

enum G {
    static let margin: CGFloat = 48
    static let col: CGFloat = 70
    static let gut: CGFloat = 24
    static let pitch: CGFloat = 94
    static func x(_ c: Int) -> CGFloat { margin + CGFloat(c - 1) * pitch }
    static func w(_ n: Int) -> CGFloat { CGFloat(n) * pitch - gut }
    static let right: CGFloat = 1152
    static let width: CGFloat = 1104
}

// MARK: Fonts

enum HN {
    static func f(_ w: String, _ size: CGFloat) -> Font {
        .custom(w.isEmpty ? "HelveticaNeue" : "HelveticaNeue-\(w)", fixedSize: size)
    }
}
func mono(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
    .system(size: size, weight: w, design: .monospaced)
}

/// Left side bearing of the first glyph, so big letters sit flush on the grid line.
func bearing(_ s: String, _ psName: String, _ size: CGFloat) -> CGFloat {
    let f = CTFontCreateWithName(psName as CFString, size, nil)
    var ch = Array(s.utf16)[0]
    var g = CGGlyph(0)
    CTFontGetGlyphsForCharacters(f, &ch, &g, 1)
    var r = CGRect.zero
    CTFontGetBoundingRectsForGlyphs(f, .horizontal, &g, &r, 1)
    return r.minX
}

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
           color: Color? = nil, width: CGFloat? = nil, trailing: Bool = false, bold: Bool = false) -> some View {
    cap(s.uppercased(), HN.f(bold ? "Bold" : "Medium", size), size: size, color: color ?? th.mute,
        x: x, base: base, tracking: 1.8, width: width, trailing: trailing)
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
    var body: some View {
        Layer {
            rect(G.margin, 26, G.width, 2, th.ink)
            label("Tell", th, x: G.x(1), base: 49, size: 11, color: th.ink, bold: true)
            label(section, th, x: G.x(5), base: 49, size: 11, color: th.ink)
            label("Slide  \u{00B7}  Tell  \u{00B7}  12 rounds", th, x: G.x(8), base: 49, size: 11,
                  width: G.w(5), trailing: true)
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
}
let springA = Spring(response: 0.35, z: 0.8)
let springB = Spring(response: 0.30, z: 0.8)
let sampleTimes: [Double] = (0..<14).map { 0.52 * Double($0) / 13 }

/// Largest gap between the two motions, found on a fine grid.
let gapPeak: (t: Double, diff: Double) = {
    var best = (t: 0.0, diff: 0.0)
    var t = 0.0
    while t <= 0.52 {
        let d = abs(springB.p(t) - springA.p(t))
        if d > best.diff { best = (t, d) }
        t += 0.001
    }
    return best
}()
/// Travel in points chosen so the largest gap measures exactly 75 pt.
let travelPt: Double = 75 / gapPeak.diff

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

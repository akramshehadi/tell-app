import SwiftUI
import AppKit

// MARK: - Theme

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

struct Theme {
    let dark: Bool
    let bg: Color
    let titleBar: Color
    let ink: Color
    let silver: Color
    let amber: Color
    let blue: Color
    let grain: Color
    let vignette: Color
    let vignetteAlpha: Double

    var ink2: Color { ink.opacity(dark ? 0.66 : 0.70) }
    var ink3: Color { ink.opacity(dark ? 0.48 : 0.56) }
    var hair: Color { ink.opacity(dark ? 0.17 : 0.22) }
    var keyStroke: Color { ink.opacity(dark ? 0.34 : 0.40) }

    static let dark = Theme(
        dark: true,
        bg: Color(hex: 0x0F0E0C),
        titleBar: Color(hex: 0x151411),
        ink: Color(hex: 0xEAE6DC),
        silver: Color(hex: 0xEDEAE2),
        amber: Color(hex: 0xF0A83A),
        blue: Color(hex: 0x62A2EA),
        grain: Color(hex: 0xFFF4DE),
        vignette: Color(hex: 0x030201),
        vignetteAlpha: 0.55)

    static let light = Theme(
        dark: false,
        bg: Color(hex: 0xF3EEE2),
        titleBar: Color(hex: 0xEAE4D5),
        ink: Color(hex: 0x1D1810),
        silver: Color(hex: 0x1D1810),
        amber: Color(hex: 0xA95F06),
        blue: Color(hex: 0x1F5C9F),
        grain: Color(hex: 0x3A2A10),
        vignette: Color(hex: 0x8A7448),
        vignetteAlpha: 0.20)
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.dark }
extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Type

extension Font {
    static func sans(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .default) }
    static func mono(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .monospaced) }
    static func serif(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .serif) }
}

/// Small tracked capitals, like engraving on an instrument.
struct Cap: View {
    @Environment(\.theme) var t
    let text: String
    var size: CGFloat = 10.5
    var tracking: CGFloat = 2.4
    var color: Color? = nil
    var mono = false
    var body: some View {
        Text(text.uppercased())
            .font(mono ? .mono(size, .medium) : .sans(size, .medium))
            .tracking(tracking)
            .foregroundColor(color ?? t.ink3)
    }
}

struct Keycap: View {
    @Environment(\.theme) var t
    let label: String
    var body: some View {
        Text(label)
            .font(.mono(10.5, .medium))
            .tracking(0.6)
            .foregroundColor(t.ink2)
            .padding(.horizontal, 6)
            .frame(minWidth: 22, minHeight: 20)
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).stroke(t.keyStroke, lineWidth: 0.75))
    }
}

// MARK: - Spring maths (as specified)

struct SpringCurve {
    let response: Double
    let z: Double
    func progress(_ t: Double) -> Double {
        let w = 2 * Double.pi / response
        let wd = w * (1 - z * z).squareRoot()
        return 1 - exp(-z * w * t) * (cos(wd * t) + (z * w / wd) * sin(wd * t))
    }
}

enum Motion {
    static let a = SpringCurve(response: 0.35, z: 0.8)
    static let b = SpringCurve(response: 0.30, z: 0.8)
    static let gapTime = 0.100
    /// Travel in points chosen so that the largest gap, at 100 ms, is exactly 75 pt.
    static var travelPt: Double { 75.0 / (b.progress(gapTime) - a.progress(gapTime)) }
}

// MARK: - Procedural film grain and vignette

struct SplitMix {
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}

struct Grain: View {
    @Environment(\.theme) var t
    var body: some View {
        Canvas { ctx, size in
            var g = SplitMix(s: 0xC0FFEE)
            for _ in 0..<9000 {
                let x = g.unit() * size.width
                let y = g.unit() * size.height
                let a = 0.012 + g.unit() * g.unit() * (t.dark ? 0.085 : 0.075)
                let d = 0.7 + g.unit() * 0.7
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                         with: .color(t.grain.opacity(a)))
            }
        }
        .allowsHitTesting(false)
    }
}

struct Vignette: View {
    @Environment(\.theme) var t
    var body: some View {
        Rectangle()
            .fill(RadialGradient(colors: [.clear, t.vignette.opacity(t.vignetteAlpha)],
                                 center: .center, startRadius: 330, endRadius: 780))
            .allowsHitTesting(false)
    }
}

// MARK: - Window chrome

struct TitleBar: View {
    @Environment(\.theme) var t
    var body: some View {
        ZStack {
            t.titleBar
            HStack(spacing: 8) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { c in
                    Circle().fill(Color(hex: UInt32(c)).opacity(t.dark ? 0.82 : 0.95)).frame(width: 12, height: 12)
                }
                Spacer()
            }
            .padding(.leading, 20)
            Text("Tell")
                .font(.sans(13, .semibold))
                .foregroundColor(t.ink2)
        }
        .frame(width: 1200, height: 52)
        .overlay(alignment: .bottom) { Rectangle().fill(t.hair).frame(height: 0.5) }
    }
}

struct WindowFrame<Content: View>: View {
    let theme: Theme
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(spacing: 0) {
            TitleBar()
            ZStack(alignment: .topLeading) {
                theme.bg
                Vignette()
                content()
                Grain()
            }
            .frame(width: 1200, height: 728, alignment: .topLeading)
            .clipped()
        }
        .frame(width: 1200, height: 780)
        .environment(\.theme, theme)
    }
}

struct Header: View {
    @Environment(\.theme) var t
    let right: String
    var body: some View {
        HStack {
            Text("TELL").font(.sans(11, .semibold)).tracking(5).foregroundColor(t.ink)
            Spacer()
            Text(right).font(.mono(11, .medium)).tracking(2.2).foregroundColor(t.ink3)
        }
        .frame(width: 1056, height: 14)
        .offset(x: 72, y: 34)
    }
}

struct Hairline: View {
    @Environment(\.theme) var t
    var width: CGFloat = 1056
    var body: some View { Rectangle().fill(t.hair).frame(width: width, height: 0.5) }
}

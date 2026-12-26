import SwiftUI
import AppKit
import CoreText

// MARK: Theme
//
// One file holds every visual token, so the app can lift it as it is.
// Paper and ink, one vermilion. Flat: no shadows, no gradients, corner radius 0
// except the stimulus object (4 pt) and keycap hints (3 pt).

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
    let bg: Color          // the ground
    let ink: Color         // type and rules at 100%
    let isDark: Bool

    /// Vermilion means the unknown or the finding: X, the full stop of the verdict,
    /// the gap bracket, a focused field. Nothing else. Begin is the one vermilion block.
    /// 4.2 to 1 on paper and 4.3 to 1 on the dark ground, so it needs no lightening.
    let accent = Color(hex: 0xE03A1E)
    let onAccent = Color(hex: 0xFBFAF7)

    /// A and B, on result screens only. Each passes 3 to 1 on both grounds
    /// (amber 3.2 / 5.7, blue 4.0 / 4.5) and is always doubled by a letter and by position.
    let amber = Color(hex: 0xBE8200)
    let blue = Color(hex: 0x3B7BE0)

    var mute: Color { ink.opacity(0.60) }     // secondary text
    var faint: Color { ink.opacity(0.38) }    // tertiary, disabled outlines
    var hair: Color { ink.opacity(0.14) }     // hairlines
    var band: Color { ink.opacity(0.04) }     // the stage surface
    /// Glyph colour on a solid ink block.
    var onInk: Color { bg }

    static let light = Theme(bg: Color(hex: 0xFBFAF7), ink: Color(hex: 0x111111), isDark: false)
    static let dark = Theme(bg: Color(hex: 0x111111), ink: Color(hex: 0xF2F0EA), isDark: true)

    static let keycapRadius: CGFloat = 3
    static let objectRadius: CGFloat = 4
    static let objectSize: CGFloat = 40
}

// MARK: 12-column grid (1200 pt wide, 48 margin, 70 column, 24 gutter, 8 pt baseline unit)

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

// MARK: Fonts. Helvetica Neue and SF Mono both ship with macOS.

enum HN {
    static func f(_ w: String, _ size: CGFloat) -> Font {
        .custom(w.isEmpty ? "HelveticaNeue" : "HelveticaNeue-\(w)", fixedSize: size)
    }
    /// Tabular figures, for any number that can change.
    static func n(_ w: String, _ size: CGFloat) -> Font { f(w, size).monospacedDigit() }
}
func mono(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
    .system(size: size, weight: w, design: .monospaced).monospacedDigit()
}
func nsMono(_ size: CGFloat, _ w: NSFont.Weight = .regular) -> NSFont {
    NSFont.monospacedSystemFont(ofSize: size, weight: w)
}
func textWidth(_ s: String, _ f: NSFont, tracking: CGFloat = 0) -> CGFloat {
    let a = NSAttributedString(string: s, attributes: [.font: f, .kern: tracking])
    return a.size().width
}
func hnWidth(_ s: String, _ ps: String, _ size: CGFloat, tracking: CGFloat = 0) -> CGFloat {
    textWidth(s, NSFont(name: ps, size: size)!, tracking: tracking)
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

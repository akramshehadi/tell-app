import AppKit
import CoreText
import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: opacity)
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    /// A colour that resolves against the appearance it is drawn in, so one value serves light and dark.
    static func dynamic(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: dark) : NSColor(hex: light)
        }
    }
}

/// Every visual token. Paper and ink and one vermilion. Flat: no shadows, no gradients, radius 0 except
/// the stimulus object and keycap hints.
struct Theme {
    let bg: Color
    let ink: Color
    let isDark: Bool

    /// Vermilion marks the unknown or the finding: X, the verdict's full stop, the gap bracket, a focused field.
    /// Begin is the one vermilion block.
    let accent = Color(hex: 0xE03A1E)
    let onAccent = Color(hex: 0xFBFAF7)
    /// A and B, on result screens only.
    let amber = Color(hex: 0xBE8200)
    let blue = Color(hex: 0x3B7BE0)

    var mute: Color { ink.opacity(0.60) }
    var faint: Color { ink.opacity(0.38) }
    var hair: Color { ink.opacity(0.14) }
    var band: Color { ink.opacity(0.04) }
    var onInk: Color { bg }

    static let light = Theme(bg: Color(hex: 0xFBFAF7), ink: Color(hex: 0x111111), isDark: false)
    static let dark = Theme(bg: Color(hex: 0x111111), ink: Color(hex: 0xF2F0EA), isDark: true)

    static let keycapRadius: CGFloat = 3
    static let objectRadius: CGFloat = 4
    static let objectSize: CGFloat = 40

    static let windowBackground = NSColor.dynamic(light: 0xFBFAF7, dark: 0x111111)
    static let stageObject = NSColor.dynamic(light: 0x111111, dark: 0xF2F0EA)
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.light }
private struct PageKey: EnvironmentKey { static let defaultValue = Page(size: CGSize(width: 1200, height: 780)) }
private struct ForcedFocusKey: EnvironmentKey { static let defaultValue: String? = nil }
private struct FrozenPhaseKey: EnvironmentKey { static let defaultValue: Double? = nil }

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
    var page: Page {
        get { self[PageKey.self] }
        set { self[PageKey.self] = newValue }
    }
    /// Snapshot rendering has no key window, so it names the control that should look focused.
    var forcedFocus: String? {
        get { self[ForcedFocusKey.self] }
        set { self[ForcedFocusKey.self] = newValue }
    }
    /// Snapshots hold the reveal at one moment of its clock instead of running it.
    var frozenPhase: Double? {
        get { self[FrozenPhaseKey.self] }
        set { self[FrozenPhaseKey.self] = newValue }
    }
}

/// The 12-column grid: 24 pt gutters, margins of at least 48 pt, content at most 1400 pt wide and centred.
struct Grid: Equatable {
    static let minMargin: CGFloat = 48
    static let gutter: CGFloat = 24
    static let maxContent: CGFloat = 1400

    let width: CGFloat
    var content: CGFloat { min(width - 2 * Self.minMargin, Self.maxContent) }
    var margin: CGFloat { (width - content) / 2 }
    var pitch: CGFloat { (content + Self.gutter) / 12 }
    var right: CGFloat { margin + content }
    func x(_ column: Int) -> CGFloat { margin + CGFloat(column - 1) * pitch }
    func w(_ columns: Int) -> CGFloat { CGFloat(columns) * pitch - Self.gutter }
}

/// The window below its title bar. Screens draw in this space, origin at its top left, y down.
struct Page: Equatable {
    static let titleBar: CGFloat = 40

    var size: CGSize
    var grid: Grid { Grid(width: size.width) }
    var width: CGFloat { size.width }
    var height: CGFloat { max(0, size.height - Self.titleBar) }
}

/// 0 at `lo`, 1 at `hi`, clamped: how far a window has grown from its minimum toward the design size.
func ease(_ value: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(1, max(0, (value - lo) / (hi - lo))) }
func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }

// MARK: Fonts. Helvetica Neue and SF Mono both ship with macOS.

enum HN {
    static func f(_ weight: String, _ size: CGFloat) -> Font {
        .custom(weight.isEmpty ? "HelveticaNeue" : "HelveticaNeue-\(weight)", fixedSize: size)
    }
    /// Tabular figures, for any number that can change.
    static func n(_ weight: String, _ size: CGFloat) -> Font { f(weight, size).monospacedDigit() }
}

func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .monospaced).monospacedDigit()
}

func nsMono(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
    NSFont.monospacedSystemFont(ofSize: size, weight: weight)
}

func hnWidth(_ text: String, _ postScript: String, _ size: CGFloat, tracking: CGFloat = 0) -> CGFloat {
    let font = NSFont(name: postScript, size: size) ?? NSFont.systemFont(ofSize: size)
    return NSAttributedString(string: text, attributes: [.font: font, .kern: tracking]).size().width
}

/// Left side bearing of the first glyph, so big letters sit flush on the grid line.
func bearing(_ text: String, _ postScript: String, _ size: CGFloat) -> CGFloat {
    guard var unit = text.utf16.first else { return 0 }
    let font = CTFontCreateWithName(postScript as CFString, size, nil)
    var glyph = CGGlyph(0)
    CTFontGetGlyphsForCharacters(font, &unit, &glyph, 1)
    var box = CGRect.zero
    CTFontGetBoundingRectsForGlyphs(font, .horizontal, &glyph, &box, 1)
    return box.minX
}

func textWidth(_ text: String, _ font: NSFont, tracking: CGFloat = 0) -> CGFloat {
    NSAttributedString(string: text, attributes: [.font: font, .kern: tracking]).size().width
}

/// The largest mono size, at most `size`, at which `text` fits `avail`, but never below `floor`.
func fitMono(_ text: String, size: CGFloat, avail: CGFloat, floor floorSize: CGFloat = 9.5, weight: NSFont.Weight = .regular) -> CGFloat {
    let width = textWidth(text, nsMono(size, weight))
    guard width > avail, width > 0 else { return size }
    return max(floorSize, (size * avail / width * 2).rounded(.down) / 2)
}

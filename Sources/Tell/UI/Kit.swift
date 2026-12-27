import AppKit
import SwiftUI

// Absolute-position primitives. Screens place everything by its grid column and a y in page space, inside
// a `Surface`. Everything here is decoration except `cap`, which carries text.

/// The parent of every placed element: fills the page and lays children from its top left corner.
struct Surface<Content: View>: View {
    let content: Content
    init(@ViewBuilder _ content: () -> Content) { self.content = content() }
    var body: some View {
        ZStack(alignment: .topLeading) { content }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) -> some View {
    Rectangle().fill(color).frame(width: w, height: h).marked().offset(x: x, y: y).accessibilityHidden(true)
}

func frameRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color, _ lineWidth: CGFloat = 1) -> some View {
    Rectangle().strokeBorder(color, lineWidth: lineWidth).frame(width: w, height: h).marked().offset(x: x, y: y)
        .accessibilityHidden(true)
}

/// A Canvas over the whole page, for geometry.
func canvas(_ draw: @escaping (GraphicsContext, CGSize) -> Void) -> some View {
    Canvas { context, size in draw(context, size) }
        .frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(false).accessibilityHidden(true)
}

func seg(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: x1, y: y1))
    path.addLine(to: CGPoint(x: x2, y: y2))
    return path
}

/// Text placed by baseline: `base` is the y of the baseline and the view is exactly cap-height tall.
func cap(
    _ text: Text, size: CGFloat, x: CGFloat, base: CGFloat, width: CGFloat? = nil, trailing: Bool = false,
    lsb: CGFloat = 0, centered: Bool = false, words: String? = nil, display: Bool = false
) -> some View {
    let capHeight = size * 0.714
    return text.fixedSize().markedText(words ?? "text", capHeight: capHeight, bearing: lsb, display: display)
        .alignmentGuide(.top) { $0[.firstTextBaseline] - capHeight }
        .alignmentGuide(.bottom) { $0[.firstTextBaseline] }
        .frame(width: width, height: capHeight, alignment: centered ? .top : (trailing ? .topTrailing : .topLeading))
        .capSpace()
        .offset(x: x - lsb, y: base - capHeight)
}

func cap(
    _ string: String, _ font: Font, size: CGFloat, color: Color, x: CGFloat, base: CGFloat, tracking: CGFloat = 0,
    width: CGFloat? = nil, trailing: Bool = false, lsb: CGFloat = 0, centered: Bool = false, display: Bool = false
) -> some View {
    cap(
        Text(string).font(font).tracking(tracking).foregroundColor(color),
        size: size, x: x, base: base, width: width, trailing: trailing, lsb: lsb, centered: centered, words: string,
        display: display)
}

/// Small caps label, the engraving on the instrument.
func label(
    _ string: String, _ theme: Theme, x: CGFloat, base: CGFloat, size: CGFloat = 10, color: Color? = nil,
    width: CGFloat? = nil, trailing: Bool = false, bold: Bool = false, centered: Bool = false
) -> some View {
    cap(
        string.uppercased(), HN.f(bold ? "Bold" : "Medium", size), size: size, color: color ?? theme.mute,
        x: x, base: base, tracking: 1.6, width: width, trailing: trailing, centered: centered)
}

/// Text with the letter X in vermilion, everywhere X is the unknown.
func withX(_ string: String, _ theme: Theme, _ color: Color? = nil) -> Text {
    var out = Text("")
    for character in string {
        let tint = character == "X" ? theme.accent : (color ?? theme.ink)
        out = Text("\(out)\(Text(String(character)).foregroundColor(tint))")
    }
    return out
}

/// Keycap hint: 1 pt square outline, mono label.
func keycap(
    _ string: String, _ theme: Theme, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat = 24, color: Color? = nil,
    size: CGFloat = 11
) -> some View {
    ZStack(alignment: .topLeading) {
        Rectangle()
            .strokeBorder(color ?? theme.mute, lineWidth: 1)
            .frame(width: w, height: h).offset(x: x, y: y).accessibilityHidden(true)
        cap(
            string, mono(size, .medium), size: size, color: color ?? theme.ink, x: x, base: y + h / 2 + size * 0.357,
            width: w, centered: true
        ).accessibilityHidden(true)
    }
}

/// Shortcut hint such as the one at the right of an action: SF Pro, 11 pt medium, 60% ink.
func shortcutHint(_ string: String, _ theme: Theme, x: CGFloat, base: CGFloat, width: CGFloat) -> some View {
    cap(string, .system(size: 11, weight: .medium), size: 11, color: theme.mute, x: x, base: base, width: width, trailing: true)
        .accessibilityHidden(true)
}

/// `string` cut in the middle with an ellipsis until it fits `width`, so the start and the end both show.
func middleTruncated(_ string: String, _ font: NSFont, to width: CGFloat) -> String {
    guard textWidth(string, font) > width else { return string }
    var keep = string.count
    while keep > 2 {
        keep -= 1
        let head = string.prefix((keep + 1) / 2), tail = string.suffix(keep / 2)
        let candidate = "\(head)…\(tail)"
        if textWidth(candidate, font) <= width { return candidate }
    }
    return "…"
}

/// `string` cut at the end with an ellipsis until it fits `width`, so the start, which says most, always shows.
func tailTruncated(_ string: String, _ font: NSFont, to width: CGFloat) -> String {
    guard textWidth(string, font) > width else { return string }
    var kept = string
    while kept.count > 1, textWidth(kept + "\u{2026}", font) > width { kept.removeLast() }
    return kept.trimmingCharacters(in: .whitespaces) + "\u{2026}"
}

/// `text` set in mono: shrunk first, down to `floor`, then cut in the middle, so it always stays inside `avail`.
func fitLine(
    _ text: String, size: CGFloat, avail: CGFloat, floor: CGFloat = 10, weight: NSFont.Weight = .regular
) -> (text: String, size: CGFloat) {
    let fitted = fitMono(text, size: size, avail: avail, floor: floor, weight: weight)
    return (middleTruncated(text, nsMono(fitted, weight), to: avail), fitted)
}

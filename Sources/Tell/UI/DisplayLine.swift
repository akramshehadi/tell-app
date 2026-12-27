import SwiftUI

/// The one display line a screen leads with (the verdict, the Limit headline, the Logbook title) and the line under it.
/// They share where the capitals start, how big the verdict may be, and how the line under it is set, so the three
/// screens read as one family at every window size.
enum DisplayLine {
    /// From the top of the page, which is the header rule's line, down to the cap line of the display text.
    static let capTop: CGFloat = 72
    /// The Logbook title's size, which a verdict is never set below while its width allows.
    static let titleSize: CGFloat = 72
    /// The least a verdict or headline is set, in any window.
    static let floorSize: CGFloat = 56
    static let capRatio: CGFloat = 0.714

    static func base(size: CGFloat) -> CGFloat { capTop + size * capRatio }

    /// `t` is 0 in the shortest window and 1 once the page has room to spare.
    static func subtitleSize(_ t: CGFloat) -> CGFloat { lerp(14, 18, min(1, max(0, t))) }
    static func subtitleBase(headlineBase: CGFloat, size: CGFloat, _ t: CGFloat) -> CGFloat {
        headlineBase + size * 0.21 + lerp(14, 22, min(1, max(0, t)))
    }

    /// `text` broken at spaces into lines no wider than `width` when set at `size`.
    static func lines(_ text: String, size: CGFloat, width: CGFloat) -> [String] {
        var lines: [String] = []
        var line = ""
        for word in text.split(separator: " ").map(String.init) {
            let next = line.isEmpty ? word : line + " " + word
            if line.isEmpty || hnWidth(next, "HelveticaNeue", size) <= width {
                line = next
            } else {
                lines.append(line)
                line = word
            }
        }
        if !line.isEmpty { lines.append(line) }
        return lines
    }

    /// A sentence about the result is ink; a secondary note, such as why a test ended where it did, is mute.
    static func subtitle(
        _ text: String, theme: Theme, size: CGFloat, x: CGFloat, base: CGFloat, width: CGFloat? = nil, secondary: Bool = false
    ) -> some View {
        cap(text, HN.f("Regular", size), size: size, color: secondary ? theme.mute : theme.ink, x: x, base: base, width: width)
    }
}

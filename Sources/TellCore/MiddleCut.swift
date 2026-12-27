import Foundation

/// A line cut in the middle with an ellipsis, so its start and its end both show.
public enum MiddleCut {
    /// `text` whole if it `fits`, otherwise `head…tail` with as much kept as fits. A cut removes at least `leastCut`
    /// characters, because an ellipsis that stands in for one or two of them saves nothing and only looks broken.
    public static func apply(_ text: String, leastCut: Int = 1, fits: (String) -> Bool) -> String {
        guard !fits(text) else { return text }
        var keep = text.count - max(1, leastCut) + 1
        while keep > 2 {
            keep -= 1
            let candidate = "\(text.prefix((keep + 1) / 2))\u{2026}\(text.suffix(keep / 2))"
            if fits(candidate) { return candidate }
        }
        return "\u{2026}"
    }
}

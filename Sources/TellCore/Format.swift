import Foundation

enum Format {
    private static let posix = Locale(identifier: "en_US_POSIX")

    static func fixed(_ value: Double, _ decimals: Int) -> String {
        String(format: "%.\(decimals)f", locale: posix, value)
    }

    /// Shortest form up to `decimals` places: 0.35, 0, 1, 0.3.
    static func trimmed(_ value: Double, _ decimals: Int = 4) -> String {
        var text = fixed(value, decimals)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text == "-0" ? "0" : text
    }

    /// One precision wherever a percentage is shown: a decimal below 10, whole from 10. `percent` is already times 100.
    static func percent(_ percent: Double) -> String {
        let tenths = (percent * 10).rounded() / 10
        return fixed(percent, tenths >= 10 ? 0 : 1) + "%"
    }
}

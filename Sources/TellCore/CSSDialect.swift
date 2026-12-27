import Foundation

/// `cubic-bezier(...) 300ms`, `ease-in-out 200ms`, `transition: transform 0.3s ease`, and a bare `300ms`.
enum CSSDialect {
    private static let propertyName = #"\b(?:transition|animation)(?:-[a-z-]+)?\s*:"#
    private static let bezier = Pattern.make(#"cubic-bezier\s*\(([^)]*)\)"#)
    private static let steps = Pattern.make(#"\bsteps?\s*\("#)
    private static let time = Pattern.make(
        #"(?<![a-z0-9_.\-])([+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)\s?(ms|s)(?![a-z0-9_])"#)
    private static let keyword = Pattern.make(#"(?<![a-z0-9_\-])(ease-in-out|ease-in|ease-out|ease|linear)(?![a-z0-9_\-])"#)
    private static let wholeTime = Pattern.make(#"^[+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?\s?(?:ms|s)$"#)
    private static let bareNumber = Pattern.make(#"^[+-]?(?:\d+\.?\d*|\.\d+)$"#)

    private static let keywordPoints: [String: (Double, Double, Double, Double)] = [
        "ease": (0.25, 0.1, 0.25, 1),
        "ease-in": (0.42, 0, 1, 1),
        "ease-out": (0, 0, 0.58, 1),
        "ease-in-out": (0.42, 0, 0.58, 1),
    ]

    static func parse(_ original: String) throws -> ParsedSpec? {
        var text = original.lowercased().replacingOccurrences(of: "!important", with: "")
        let hasProperty = text.range(of: propertyName, options: .regularExpression) != nil
        text = text.replacingOccurrences(of: ";", with: " ")
            .replacingOccurrences(of: propertyName, with: " ", options: .regularExpression)
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if bareNumber.matches(text) {
            throw SpecParseError(
                message: "A duration needs a unit.",
                suggestion: "Try \(text)ms or \(text)s.")
        }

        let segments = splitTopLevel(text)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard var segment = segments.first else { return nil }
        var notes: [String] = []
        if segments.count > 1 {
            notes.append("Used the first of \(segments.count) transitions.")
        }

        if steps.matches(segment) {
            throw SpecParseError(
                message: "Stepped timing cannot be tested, because it has no smooth motion to compare.",
                suggestion: "Try cubic-bezier(0.4, 0, 0.2, 1) 300ms")
        }

        var points: (Double, Double, Double, Double)?
        var curveName: String?
        if let match = bezier.first(in: segment) {
            let numbers = try splitTopLevel(match.group(1) ?? "").map { try SpecChecks.number($0, name: "Each value in cubic-bezier") }
            guard numbers.count == 4 else {
                throw SpecParseError(
                    message: "cubic-bezier takes four numbers. This has \(numbers.count).",
                    suggestion: "Try cubic-bezier(0.4, 0, 0.2, 1) 300ms")
            }
            points = (numbers[0], numbers[1], numbers[2], numbers[3])
            curveName = "cubic-bezier"
            segment.removeSubrange(match.range)
        } else if let match = keyword.first(in: segment), let name = match.group(1) {
            curveName = name
            if name != "linear" { points = keywordPoints[name] }
        }

        let times = time.all(in: segment)
        var duration: Double?
        if let first = times.first, let value = first.group(1), let unit = first.group(2) {
            let amount = try SpecChecks.number(value, name: "The duration")
            duration = unit == "ms" ? amount / 1000 : amount
            if times.count > 1 { notes.append("Ignored the delay.") }
        }

        if curveName == nil {
            if let duration, wholeTime.matches(text) {
                let spec = try SpecChecks.bezier(0.42, 0, 0.58, 1, duration: duration)
                return ParsedSpec(spec: spec, dialect: .shorthand, note: "No curve given, so I used ease-in-out.")
            }
            if hasProperty, let duration {
                let (a, b, c, d) = keywordPoints["ease"]!
                notes.append("No curve given, so I used ease, which is the CSS default.")
                return ParsedSpec(
                    spec: try SpecChecks.bezier(a, b, c, d, duration: duration),
                    dialect: .css, note: notes.joined(separator: " "))
            }
            return nil
        }

        guard let duration else {
            let name = curveName ?? "That"
            throw SpecParseError(
                message: "\(name) needs a duration.",
                suggestion: "Try \(name == "cubic-bezier" ? "cubic-bezier(0.4, 0, 0.2, 1)" : name) 300ms")
        }

        let spec: MotionSpec
        if let (a, b, c, d) = points {
            spec = try SpecChecks.bezier(a, b, c, d, duration: duration)
        } else {
            spec = .linear(duration: try SpecChecks.seconds(duration, name: "The duration"))
        }
        return ParsedSpec(spec: spec, dialect: .css, note: notes.isEmpty ? nil : notes.joined(separator: " "))
    }
}

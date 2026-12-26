import Foundation

public struct ParsedSpec: Equatable, Sendable {
    public let spec: MotionSpec
    public let dialect: Dialect
    public let note: String?

    public init(spec: MotionSpec, dialect: Dialect, note: String? = nil) {
        self.spec = spec
        self.dialect = dialect
        self.note = note
    }
}

public enum Dialect: String, Codable, Sendable { case swiftUI, css, object, shorthand }

public struct SpecParseError: Error, Equatable, Sendable {
    public let message: String
    public let suggestion: String?

    public init(message: String, suggestion: String? = nil) {
        self.message = message
        self.suggestion = suggestion
    }
}

public enum SpecParser {
    static let defaultSuggestion = "Try .spring(response: 0.35, dampingFraction: 0.8) or cubic-bezier(0.4, 0, 0.2, 1) 300ms"

    public static func parse(_ text: String) -> Result<ParsedSpec, SpecParseError> {
        do {
            return .success(try parsed(text))
        } catch let error as SpecParseError {
            return .failure(error)
        } catch {
            return .failure(unreadable)
        }
    }

    static let unreadable = SpecParseError(
        message: "I could not read that as an animation.", suggestion: defaultSuggestion)

    private static func parsed(_ text: String) throws -> ParsedSpec {
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = trimmed.last, last == ";" || last == "," || last.isWhitespace {
            trimmed.removeLast()
        }
        if trimmed.isEmpty { throw unreadable }

        let result = try SwiftUIDialect.parse(trimmed) ?? ObjectDialect.parse(trimmed) ?? CSSDialect.parse(trimmed)
        guard let result else { throw unreadable }
        _ = try SpecChecks.settles(result.spec)
        return result
    }
}

/// Shared number reading and range checks. Messages name the parameter the person typed.
enum SpecChecks {
    static let numberPattern = Pattern.make(#"^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$"#)

    static func number(_ raw: String, name: String) throws -> Double {
        let text = raw.trimmingCharacters(in: .whitespaces)
        guard numberPattern.matches(text), let value = Double(text), value.isFinite else {
            throw SpecParseError(message: "\(name) must be a finite number.", suggestion: SpecParser.defaultSuggestion)
        }
        return value
    }

    static let responseSuggestion = "Try a value like 0.35."
    static let durationSuggestion = "Try a duration like 300ms."
    static let secondsSuggestion = "Try a duration like 0.3."
    static let longestSettling = 10.0

    /// A spring's response and a curve's duration are both seconds, but only the first is a spring setting.
    static func seconds(_ value: Double, name: String, suggestion: String = durationSuggestion) throws -> Double {
        guard value >= 0.01, value <= 10 else {
            throw SpecParseError(
                message: "\(name) must be between 0.01 and 10 seconds.",
                suggestion: suggestion)
        }
        return value
    }

    /// Durations stop at 10 seconds, and so does the time a spring takes to come to rest.
    static func settles(_ spec: MotionSpec) throws -> MotionSpec {
        guard case .spring = spec else { return spec }
        let settling = spec.settlingDuration
        guard settling > longestSettling else { return spec }
        let took = settling > 30 ? "more than 30 s" : "\(Format.fixed(settling, 0)) s"
        throw SpecParseError(
            message: "That spring takes \(took) to settle, and the limit is 10 s.",
            suggestion: "Try a shorter response or more damping.")
    }

    static func dampingRatio(_ value: Double, name: String) throws -> Double {
        if value <= 0 {
            throw SpecParseError(message: "\(name) must be above 0.", suggestion: "Try 0.8 for a small bounce or 1 for none.")
        }
        guard value >= 0.01, value <= 10 else {
            throw SpecParseError(message: "\(name) must be between 0.01 and 10.", suggestion: "Try 0.8 for a small bounce or 1 for none.")
        }
        return value
    }

    /// SwiftUI's mapping: bounce 0...1 lowers the ratio, negative bounce raises it.
    static func ratio(bounce: Double, name: String) throws -> Double {
        let ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)
        guard bounce > -1, bounce < 1, ratio >= 0.01, ratio <= 10 else {
            throw SpecParseError(message: "\(name) must be between -0.9 and 0.99.", suggestion: "Try 0.3 for a gentle bounce.")
        }
        return ratio
    }

    static func physicalSpring(mass: Double, stiffness: Double, damping: Double) throws -> MotionSpec {
        guard mass > 0, stiffness > 0, damping > 0 else {
            throw SpecParseError(
                message: "mass, stiffness and damping must all be above 0.",
                suggestion: "Try stiffness: 300, damping: 30")
        }
        let response = try seconds(2 * Double.pi / (stiffness / mass).squareRoot(), name: "The response these values give", suggestion: responseSuggestion)
        let ratio = try dampingRatio(damping / (2 * (stiffness * mass).squareRoot()), name: "The damping ratio these values give")
        return .spring(response: response, dampingRatio: ratio)
    }

    static func bezier(
        _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, duration: Double, suggestion: String = durationSuggestion
    ) throws -> MotionSpec {
        guard (0...1).contains(x1), (0...1).contains(x2) else {
            throw SpecParseError(
                message: "The x control points of a curve must be between 0 and 1.",
                suggestion: "Try cubic-bezier(0.4, 0, 0.2, 1) 300ms")
        }
        return .bezier(x1: x1, y1: y1, x2: x2, y2: y2, duration: try seconds(duration, name: "The duration", suggestion: suggestion))
    }
}

/// Small wrapper so patterns are compiled once and callers do not touch NSRange.
struct Pattern {
    let expression: NSRegularExpression

    static func make(_ pattern: String, caseInsensitive: Bool = false) -> Pattern {
        // Patterns are literals in this module and exercised by tests.
        Pattern(expression: try! NSRegularExpression(pattern: pattern, options: caseInsensitive ? [.caseInsensitive] : []))
    }

    func matches(_ text: String) -> Bool { first(in: text) != nil }

    func first(in text: String) -> Match? { all(in: text).first }

    func all(in text: String) -> [Match] {
        let range = NSRange(text.startIndex..., in: text)
        return expression.matches(in: text, range: range).map { Match(result: $0, text: text) }
    }

    struct Match {
        let result: NSTextCheckingResult
        let text: String

        var range: Range<String.Index> { Range(result.range, in: text)! }

        func group(_ index: Int) -> String? {
            let nsRange = result.range(at: index)
            guard nsRange.location != NSNotFound, let range = Range(nsRange, in: text) else { return nil }
            return String(text[range])
        }
    }
}

/// Splits on commas that are not inside brackets.
func splitTopLevel(_ text: String) -> [String] {
    var parts: [String] = []
    var depth = 0
    var current = ""
    for character in text {
        switch character {
        case "(", "[", "{": depth += 1
        case ")", "]", "}": depth = max(0, depth - 1)
        default: break
        }
        if character == ",", depth == 0 {
            parts.append(current)
            current = ""
        } else {
            current.append(character)
        }
    }
    parts.append(current)
    return parts
}

import Foundation
import SwiftUI

/// `.spring(...)`, `.easeInOut(duration:)`, `.timingCurve(...)`, `Spring(...)` and the wrappers around them.
enum SwiftUIDialect {
    private static let token = Pattern.make(
        #"(?<![A-Za-z0-9_\-])(Animation\s*\.\s*|Spring\s*\.\s*|\.\s*)?(interpolatingSpring|interactiveSpring|spring|smooth|snappy|bouncy|easeInOut|easeIn|easeOut|linear|timingCurve|Spring)(?![A-Za-z0-9_\-])"#)
    private static let label = Pattern.make(#"^[A-Za-z_][A-Za-z0-9_]*$"#)

    private static let springLabels: Set<String> = [
        "response", "dampingFraction", "dampingRatio", "duration", "bounce", "blendDuration",
        "mass", "stiffness", "damping", "initialVelocity",
    ]

    static func parse(_ text: String) throws -> ParsedSpec? {
        for match in token.all(in: text) {
            guard let name = match.group(2) else { continue }
            let prefix = (match.group(1) ?? "").filter { !$0.isWhitespace }
            let rest = text[match.range.upperBound...]
            let next = rest.first { !$0.isWhitespace }
            guard accepts(name: name, prefix: prefix, followedByParen: next == "(") else { continue }
            let (arguments, remainder) = try argumentText(after: rest)
            let built = try build(name: name, prefix: prefix, arguments: arguments)
            return ParsedSpec(spec: built.spec, dialect: built.dialect, note: ignoredNote(after: remainder))
        }
        return nil
    }

    private static func accepts(name: String, prefix: String, followedByParen: Bool) -> Bool {
        switch name {
        case "Spring": return prefix.isEmpty && followedByParen
        case "linear": return !prefix.isEmpty
        default:
            if prefix == "Spring." { return ["smooth", "snappy", "bouncy"].contains(name) }
            return !prefix.isEmpty || followedByParen
        }
    }

    /// The text between the parentheses that follow the name (nil when there are none), and what comes after them.
    private static func argumentText(after rest: Substring) throws -> (content: String?, remainder: Substring) {
        let trimmed = rest.drop { $0.isWhitespace }
        guard trimmed.first == "(" else { return (nil, trimmed) }
        var depth = 0
        var content = ""
        var index = trimmed.startIndex
        while index < trimmed.endIndex {
            let character = trimmed[index]
            index = trimmed.index(after: index)
            if character == "(" {
                depth += 1
                if depth == 1 { continue }
            } else if character == ")" {
                depth -= 1
                if depth == 0 { return (content, trimmed[index...]) }
            }
            content.append(character)
        }
        throw SpecParseError(
            message: "The parentheses in that animation do not match.",
            suggestion: SpecParser.defaultSuggestion)
    }

    private static let modifier = Pattern.make(#"^\s*\.\s*([A-Za-z_][A-Za-z0-9_]*)"#)

    /// Modifiers chained onto the animation, such as `.delay(0.2).speed(2)`, change its timing in ways Tell does not play.
    private static func ignoredNote(after remainder: Substring) -> String? {
        var names: [String] = []
        var tail = remainder
        while case let text = String(tail), let match = modifier.first(in: text), let name = match.group(1) {
            if !names.contains(name) { names.append(name) }
            tail = text[match.range.upperBound...]
            if let call = try? argumentText(after: tail) { tail = call.remainder }
        }
        if !names.isEmpty {
            let list = names.map { "." + $0 }
            let joined = list.count == 1 ? list[0] : list.dropLast().joined(separator: ", ") + " and " + list[list.count - 1]
            return "Ignores \(joined)."
        }
        if let first = tail.first(where: { !$0.isWhitespace }), first.isLetter || first.isNumber {
            return "Ignores the text after the animation."
        }
        return nil
    }

    private struct Arguments {
        var values: [String: Double] = [:]
        var positional: [Double] = []

        func has(_ names: String...) -> Bool { names.contains { values[$0] != nil } }
    }

    private static func parseArguments(_ content: String?, call: String, allowed: Set<String>) throws -> Arguments {
        var result = Arguments()
        guard let content, !content.trimmingCharacters(in: .whitespaces).isEmpty else { return result }
        var pieces = splitTopLevel(content).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        if pieces.last == "" { pieces.removeLast() }
        for piece in pieces {
            if let colon = piece.firstIndex(of: ":"),
               label.matches(piece[..<colon].trimmingCharacters(in: .whitespaces)) {
                let name = piece[..<colon].trimmingCharacters(in: .whitespaces)
                guard allowed.contains(name) else {
                    throw SpecParseError(
                        message: "I do not know the argument \"\(name)\" in \(call).",
                        suggestion: "\(call) takes: \(allowed.sorted().joined(separator: ", ")).")
                }
                let value = String(piece[piece.index(after: colon)...])
                result.values[name] = try SpecChecks.number(value, name: name)
            } else {
                result.positional.append(try SpecChecks.number(piece, name: "Each value in \(call)"))
            }
        }
        return result
    }

    private static func build(name: String, prefix: String, arguments content: String?) throws -> ParsedSpec {
        let spec: MotionSpec
        switch name {
        case "spring", "Spring":
            let args = try parseArguments(content, call: name, allowed: springLabels)
            try rejectPositional(args, call: name)
            spec = try resolveSpring(args, bare: (0.5, 1), partial: (0.5, 0.825))
        case "interactiveSpring":
            let args = try parseArguments(content, call: name, allowed: ["response", "dampingFraction", "blendDuration"])
            try rejectPositional(args, call: name)
            spec = try resolveSpring(args, bare: (0.15, 0.86), partial: (0.15, 0.86))
        case "interpolatingSpring":
            let args = try parseArguments(content, call: name, allowed: springLabels)
            try rejectPositional(args, call: name)
            spec = try resolveSpring(args, bare: (0.5, 1), partial: (0.5, 1))
        case "smooth", "snappy", "bouncy":
            let args = try parseArguments(content, call: name, allowed: ["duration", "extraBounce", "blendDuration"])
            try rejectPositional(args, call: name)
            spec = try preset(name, args)
        case "easeIn", "easeOut", "easeInOut", "linear":
            let args = try parseArguments(content, call: name, allowed: ["duration"])
            try rejectPositional(args, call: name)
            let duration = args.values["duration"] ?? 0.35
            switch name {
            case "easeIn": spec = try SpecChecks.bezier(0.42, 0, 1, 1, duration: duration, suggestion: SpecChecks.secondsSuggestion)
            case "easeOut": spec = try SpecChecks.bezier(0, 0, 0.58, 1, duration: duration, suggestion: SpecChecks.secondsSuggestion)
            case "easeInOut": spec = try SpecChecks.bezier(0.42, 0, 0.58, 1, duration: duration, suggestion: SpecChecks.secondsSuggestion)
            default: spec = .linear(duration: try SpecChecks.seconds(duration, name: "duration", suggestion: SpecChecks.secondsSuggestion))
            }
        default:
            let args = try parseArguments(content, call: name, allowed: ["duration"])
            guard args.positional.count == 4 else {
                throw SpecParseError(
                    message: "timingCurve needs four control point numbers.",
                    suggestion: ".timingCurve(0.4, 0, 0.2, 1, duration: 0.3)")
            }
            let p = args.positional
            spec = try SpecChecks.bezier(p[0], p[1], p[2], p[3], duration: args.values["duration"] ?? 0.35, suggestion: SpecChecks.secondsSuggestion)
        }
        return ParsedSpec(spec: spec, dialect: .swiftUI)
    }

    private static func rejectPositional(_ args: Arguments, call: String) throws {
        guard args.positional.isEmpty else {
            throw SpecParseError(
                message: "The values in \(call) need labels, such as response: 0.35.",
                suggestion: ".spring(response: 0.35, dampingFraction: 0.8)")
        }
    }

    /// `bare` applies with no arguments. `partial` fills whichever of response/dampingFraction is missing.
    private static func resolveSpring(
        _ args: Arguments, bare: (Double, Double), partial: (Double, Double)
    ) throws -> MotionSpec {
        let physical = args.has("mass", "stiffness", "damping")
        let responseFamily = args.has("response", "dampingFraction", "dampingRatio")
        let durationFamily = args.has("duration", "bounce")
        guard [physical, responseFamily, durationFamily].filter({ $0 }).count <= 1 else {
            throw SpecParseError(
                message: "Use one way to describe the spring: response and dampingFraction, duration and bounce, or stiffness and damping.",
                suggestion: ".spring(response: 0.35, dampingFraction: 0.8)")
        }
        if physical {
            guard let stiffness = args.values["stiffness"], let damping = args.values["damping"] else {
                throw SpecParseError(
                    message: "A spring from physical values needs both stiffness and damping.",
                    suggestion: ".interpolatingSpring(mass: 1, stiffness: 170, damping: 26)")
            }
            return try SpecChecks.physicalSpring(mass: args.values["mass"] ?? 1, stiffness: stiffness, damping: damping)
        }
        if responseFamily {
            let response = try SpecChecks.seconds(args.values["response"] ?? partial.0, name: "response", suggestion: SpecChecks.responseSuggestion)
            let ratioName = args.has("dampingRatio") ? "dampingRatio" : "dampingFraction"
            let ratio = try SpecChecks.dampingRatio(
                args.values["dampingFraction"] ?? args.values["dampingRatio"] ?? partial.1, name: ratioName)
            return .spring(response: response, dampingRatio: ratio)
        }
        if durationFamily {
            let duration = try SpecChecks.seconds(args.values["duration"] ?? 0.5, name: "duration", suggestion: SpecChecks.secondsSuggestion)
            return .spring(response: duration, dampingRatio: try SpecChecks.ratio(bounce: args.values["bounce"] ?? 0, name: "bounce"))
        }
        return .spring(response: bare.0, dampingRatio: bare.1)
    }

    /// Values come from Apple's own presets so they track the OS.
    private static func preset(_ name: String, _ args: Arguments) throws -> MotionSpec {
        let duration = try SpecChecks.seconds(args.values["duration"] ?? 0.5, name: "duration", suggestion: SpecChecks.secondsSuggestion)
        let extra = args.values["extraBounce"] ?? 0
        let spring: Spring
        switch name {
        case "smooth": spring = .smooth(duration: duration, extraBounce: extra)
        case "snappy": spring = .snappy(duration: duration, extraBounce: extra)
        default: spring = .bouncy(duration: duration, extraBounce: extra)
        }
        return .spring(
            response: try SpecChecks.seconds(spring.response, name: "The response these values give", suggestion: SpecChecks.responseSuggestion),
            dampingRatio: try SpecChecks.dampingRatio(spring.dampingRatio, name: "The damping ratio these values give"))
    }
}

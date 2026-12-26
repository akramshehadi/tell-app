import Foundation

/// `{ type: "spring", stiffness: 300, damping: 30, mass: 1 }` and the same pairs without braces.
enum ObjectDialect {
    private static let mentionsSpring = Pattern.make(#"\b(?:stiffness|damping)\b"#, caseInsensitive: true)
    private static let pair = Pattern.make(
        #"([A-Za-z_]+)\s*[:=]\s*("[^"]*"|'[^']*'|[^,}\s]*)"#)

    static func parse(_ text: String) throws -> ParsedSpec? {
        guard mentionsSpring.matches(text) else { return nil }
        var values: [String: String] = [:]
        for match in pair.all(in: text) {
            if let key = match.group(1), let value = match.group(2) {
                values[key.lowercased()] = value.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            }
        }
        if let type = values["type"], type.lowercased() != "spring" {
            throw SpecParseError(
                message: "Only spring objects can be read, and this one has type \"\(type)\".",
                suggestion: "Try { type: \"spring\", stiffness: 300, damping: 30 }")
        }
        guard let stiffness = values["stiffness"], let damping = values["damping"] else {
            throw SpecParseError(
                message: "A spring object needs both stiffness and damping.",
                suggestion: "Try { type: \"spring\", stiffness: 300, damping: 30 }")
        }
        let spec = try SpecChecks.physicalSpring(
            mass: try values["mass"].map { try SpecChecks.number($0, name: "mass") } ?? 1,
            stiffness: try SpecChecks.number(stiffness, name: "stiffness"),
            damping: try SpecChecks.number(damping, name: "damping"))
        return ParsedSpec(spec: spec, dialect: .object, note: nil)
    }
}

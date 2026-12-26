import Foundation

public enum StimulusKind: String, Codable, Sendable, CaseIterable { case slide, sheet, scale }

public enum TestMode: String, Codable, Sendable, CaseIterable { case tell, limit }

public enum Readiness: Equatable, Sendable {
    case ready
    case blocked(reason: String)
}

/// What is typed on the Bench. Parsing is derived from the text on every read, so it can never be stale.
/// Parsing a spring scans up to 30 s at 1 ms, so callers that read these in a hot path should cache.
public struct BenchDraft: Equatable, Codable, Sendable {
    public enum Field: Sendable { case a, b }

    public var mode: TestMode
    public var aText: String
    public var bText: String
    public var stimulus: StimulusKind
    public var limitDimension: LimitDimension
    public var rounds: Int

    public init(
        mode: TestMode = .tell, aText: String = "", bText: String = "",
        stimulus: StimulusKind = .slide, limitDimension: LimitDimension = .duration, rounds: Int = 12
    ) {
        self.mode = mode
        self.aText = aText
        self.bText = bText
        self.stimulus = stimulus
        self.limitDimension = limitDimension
        self.rounds = rounds
    }

    public var a: Result<ParsedSpec, SpecParseError> { SpecParser.parse(aText) }
    public var b: Result<ParsedSpec, SpecParseError> { SpecParser.parse(bText) }

    public var gap: Gap? {
        guard case let .success(parsedA) = a, case let .success(parsedB) = b else { return nil }
        return GapAnalysis.gap(parsedA.spec, parsedB.spec)
    }

    /// An empty field is not a mistake: the Bench asks for it calmly instead of showing a parse error.
    public static func isEmpty(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    public var isBlank: Bool { Self.isEmpty(aText) && Self.isEmpty(bText) }

    /// What the Bench shows at launch. A blank Bench cannot begin and says little about why,
    /// so a launch with nothing saved, or with both fields saved empty, opens on the first example.
    public static func opening(saved: BenchDraft?, rounds: Int) -> BenchDraft {
        var draft = saved ?? BenchDraft()
        draft.rounds = rounds
        if draft.isBlank, let first = Examples.all.first {
            draft.aText = first.aText
            draft.bText = first.bText
        }
        return draft
    }

    public var readiness: Readiness {
        if Self.isEmpty(aText) { return .blocked(reason: "Add an animation to A.") }
        guard case let .success(parsedA) = a else { return .blocked(reason: "Fix spec A to begin.") }
        switch mode {
        case .tell:
            if Self.isEmpty(bText) { return .blocked(reason: "Add an animation to B.") }
            guard case let .success(parsedB) = b else { return .blocked(reason: "Fix spec B to begin.") }
            if Self.sameMotion(parsedA.spec, parsedB.spec) {
                return .blocked(reason: "A and B are the same motion. There is nothing to tell apart.")
            }
        case .limit:
            guard limitDimension == .bounce else { return .ready }
            guard case .spring = parsedA.spec else { return .blocked(reason: "Bounce needs a spring.") }
            // The session owns the rule for how much bounce is left to add, so ask it.
            var rng = SystemRandomNumberGenerator()
            do {
                _ = try LimitSession(reference: parsedA.spec, dimension: .bounce, using: &rng)
            } catch {
                return .blocked(reason: "This spring has no room for more bounce.")
            }
        }
        return .ready
    }

    /// Equal specs, or a linear and a bezier that trace the same line. Only mixed kinds need the slower check.
    private static func sameMotion(_ a: MotionSpec, _ b: MotionSpec) -> Bool {
        if a == b { return true }
        switch (a, b) {
        case (.linear, .bezier), (.bezier, .linear):
            return GapAnalysis.gap(a, b).maxDifference < 1e-9
        default:
            return false
        }
    }

    /// Two lines that each parse fill A and B. Anything else goes into `field` as one line.
    public mutating func paste(_ text: String, into field: Field) {
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if lines.count == 2,
           case .success = SpecParser.parse(lines[0]),
           case .success = SpecParser.parse(lines[1]) {
            aText = lines[0]
            bText = lines[1]
            return
        }
        let joined = lines.joined(separator: " ")
        switch field {
        case .a: aText = joined
        case .b: bText = joined
        }
    }
}

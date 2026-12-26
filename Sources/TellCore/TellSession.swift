import Foundation

public enum Stimulus: String, Codable, Sendable { case a, b, x }

public enum TellError: Error, Equatable, Sendable {
    case finished
    case xNotPlayed
    case invalidTime
}

public struct TellTrial: Equatable, Codable, Sendable {
    /// Kept internal so the answer cannot be read from outside; `TellSession.spec(for:)` resolves X.
    let xIsA: Bool
    public var plays: [Stimulus: Int] = [:]
    public var answerIsA: Bool?
    public var answerSeconds: Double?

    public var isCorrect: Bool? { answerIsA.map { $0 == xIsA } }

    init(xIsA: Bool) {
        self.xIsA = xIsA
    }
}

public struct TellResult: Equatable, Codable, Sendable {
    public let correct: Int
    public let rounds: Int
    public let pValue: Double
    public let verdict: Verdict
    public let gap: Gap
    public let medianAnswerSeconds: Double
    /// One entry per round, in order: true when X was identified. Empty in logbooks written before it was kept.
    public let outcomes: [Bool]

    public init(
        correct: Int, rounds: Int, pValue: Double, verdict: Verdict, gap: Gap, medianAnswerSeconds: Double,
        outcomes: [Bool] = []
    ) {
        self.correct = correct
        self.rounds = rounds
        self.pValue = pValue
        self.verdict = verdict
        self.gap = gap
        self.medianAnswerSeconds = medianAnswerSeconds
        self.outcomes = outcomes
    }

    private enum CodingKeys: String, CodingKey {
        case correct, rounds, pValue, verdict, gap, medianAnswerSeconds, outcomes
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        correct = try container.decode(Int.self, forKey: .correct)
        rounds = try container.decode(Int.self, forKey: .rounds)
        pValue = try container.decode(Double.self, forKey: .pValue)
        verdict = try container.decode(Verdict.self, forKey: .verdict)
        gap = try container.decode(Gap.self, forKey: .gap)
        medianAnswerSeconds = try container.decode(Double.self, forKey: .medianAnswerSeconds)
        outcomes = try container.decodeIfPresent([Bool].self, forKey: .outcomes) ?? []
    }
}

public struct TellSession: Equatable, Codable, Sendable {
    public let a: MotionSpec
    public let b: MotionSpec
    public let rounds: Int
    private var trials: [TellTrial]
    public private(set) var currentIndex = 0

    /// `rounds` is 12 or 24 in the app; any positive count works.
    public init(a: MotionSpec, b: MotionSpec, rounds: Int, using rng: inout some RandomNumberGenerator) {
        precondition(rounds > 0, "A Tell session needs at least one round.")
        self.a = a
        self.b = b
        self.rounds = rounds
        trials = (0..<rounds).map { _ in TellTrial(xIsA: Bool.random(using: &rng)) }
    }

    public var isFinished: Bool { currentIndex >= rounds }

    public var canAnswer: Bool { !isFinished && (trials[currentIndex].plays[.x] ?? 0) > 0 }

    public mutating func recordPlay(_ s: Stimulus) {
        guard !isFinished else { return }
        trials[currentIndex].plays[s, default: 0] += 1
    }

    public mutating func voidLastPlay(_ s: Stimulus) {
        guard !isFinished, let count = trials[currentIndex].plays[s], count > 0 else { return }
        trials[currentIndex].plays[s] = count - 1
    }

    public mutating func answer(xIsA: Bool, after seconds: Double) throws {
        guard !isFinished else { throw TellError.finished }
        guard canAnswer else { throw TellError.xNotPlayed }
        guard seconds.isFinite, seconds >= 0 else { throw TellError.invalidTime }
        trials[currentIndex].answerIsA = xIsA
        trials[currentIndex].answerSeconds = seconds
        currentIndex += 1
    }

    public mutating func undoLastAnswer() -> Bool {
        guard currentIndex > 0 else { return false }
        currentIndex -= 1
        trials[currentIndex].answerIsA = nil
        trials[currentIndex].answerSeconds = nil
        return true
    }

    public func spec(for s: Stimulus) -> MotionSpec {
        switch s {
        case .a: return a
        case .b: return b
        case .x: return trials[min(currentIndex, rounds - 1)].xIsA ? a : b
        }
    }

    public var result: TellResult? {
        guard isFinished else { return nil }
        let correct = trials.filter { $0.isCorrect == true }.count
        let p = Stats.binomialTail(correct: correct, of: rounds)
        return TellResult(
            correct: correct, rounds: rounds, pValue: p, verdict: Verdict(pValue: p),
            gap: GapAnalysis.gap(a, b),
            medianAnswerSeconds: median(trials.compactMap(\.answerSeconds)),
            outcomes: trials.map { $0.isCorrect == true })
    }

    private func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }
}

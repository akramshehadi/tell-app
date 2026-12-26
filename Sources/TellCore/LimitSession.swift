import Foundation

public enum LimitDimension: String, Codable, Sendable { case duration, bounce }

public enum LimitError: Error, Equatable, Sendable {
    case bounceNeedsSpring
    case noRoomForMoreBounce
}

public struct LimitTrial: Equatable, Codable, Sendable {
    public let delta: Double
    public let variantFirst: Bool
    public let dimension: LimitDimension
    /// True when the person picked the first interval as the quicker (duration) or bouncier (bounce) one.
    public var answeredFirst: Bool?

    public var isCorrect: Bool? {
        // Duration: the variant is slower, so the reference is the right pick. Bounce: the variant is the right pick.
        let correctIsFirst = dimension == .duration ? !variantFirst : variantFirst
        return answeredFirst.map { $0 == correctIsFirst }
    }
}

public struct LimitResult: Equatable, Codable, Sendable {
    public let threshold: Double
    public let dimension: LimitDimension
    public let trials: Int
    public let reversals: Int
    public let hitCeiling: Bool
    public let hitFloor: Bool
    /// The delta of every trial in order, for the staircase. Empty for entries kept before it was recorded.
    public let deltas: [Double]
    /// Zero-based indexes into `deltas` of the trials that turned the staircase around.
    public let reversalRounds: [Int]

    public init(
        threshold: Double, dimension: LimitDimension, trials: Int, reversals: Int, hitCeiling: Bool, hitFloor: Bool,
        deltas: [Double] = [], reversalRounds: [Int] = []
    ) {
        self.threshold = threshold
        self.dimension = dimension
        self.trials = trials
        self.reversals = reversals
        self.hitCeiling = hitCeiling
        self.hitFloor = hitFloor
        self.deltas = deltas
        self.reversalRounds = reversalRounds
    }

    private enum CodingKeys: String, CodingKey {
        case threshold, dimension, trials, reversals, hitCeiling, hitFloor, deltas, reversalRounds
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        threshold = try c.decode(Double.self, forKey: .threshold)
        dimension = try c.decode(LimitDimension.self, forKey: .dimension)
        trials = try c.decode(Int.self, forKey: .trials)
        reversals = try c.decode(Int.self, forKey: .reversals)
        hitCeiling = try c.decode(Bool.self, forKey: .hitCeiling)
        hitFloor = try c.decode(Bool.self, forKey: .hitFloor)
        deltas = try c.decodeIfPresent([Double].self, forKey: .deltas) ?? []
        reversalRounds = try c.decodeIfPresent([Int].self, forKey: .reversalRounds) ?? []
    }
}

/// Two-down one-up staircase, which converges on 70.7% correct.
public struct LimitSession: Equatable, Codable, Sendable {
    private enum Direction: String, Codable { case down, up }

    private static let floorDelta = 0.005
    private static let minimumDampingRatio = 0.05
    public static let maxReversals = 8
    public static let maxTrials = 40
    private static let pinnedWindow = 6

    public let reference: MotionSpec
    public let dimension: LimitDimension
    public private(set) var trials: [LimitTrial]
    private let ceiling: Double
    private var correctStreak = 0
    private var lastDirection: Direction?
    private var reversalDeltas: [Double] = []
    private var reversalRounds: [Int] = []

    public init(reference: MotionSpec, dimension: LimitDimension, using rng: inout some RandomNumberGenerator) throws {
        self.reference = reference
        self.dimension = dimension
        let start: Double
        switch dimension {
        case .duration:
            ceiling = 1.0
            start = 0.40
        case .bounce:
            guard case let .spring(_, ratio) = reference else { throw LimitError.bounceNeedsSpring }
            ceiling = ratio - Self.minimumDampingRatio
            guard ceiling > Self.floorDelta else { throw LimitError.noRoomForMoreBounce }
            start = min(0.30, ceiling)
        }
        trials = [LimitTrial(delta: start, variantFirst: Bool.random(using: &rng), dimension: dimension)]
    }

    public var current: LimitTrial? {
        guard let last = trials.last, last.answeredFirst == nil else { return nil }
        return last
    }

    public var isFinished: Bool { current == nil }

    public var reversals: Int { reversalDeltas.count }

    public func specs(for trial: LimitTrial) -> (first: MotionSpec, second: MotionSpec) {
        let variant = variant(delta: trial.delta)
        return trial.variantFirst ? (variant, reference) : (reference, variant)
    }

    private func variant(delta: Double) -> MotionSpec {
        switch dimension {
        case .duration:
            return reference.scaled(time: 1 + delta)
        case .bounce:
            guard case let .spring(response, ratio) = reference else { return reference }
            return .spring(response: response, dampingRatio: max(Self.minimumDampingRatio, ratio - delta))
        }
    }

    public mutating func answer(firstWasMore: Bool, using rng: inout some RandomNumberGenerator) {
        guard var trial = trials.last, trial.answeredFirst == nil else { return }
        trial.answeredFirst = firstWasMore
        trials[trials.count - 1] = trial

        var direction: Direction?
        if trial.isCorrect == true {
            correctStreak += 1
            if correctStreak == 2 {
                correctStreak = 0
                direction = .down
            }
        } else {
            correctStreak = 0
            direction = .up
        }

        var next = trial.delta
        if let direction {
            if let lastDirection, lastDirection != direction {
                reversalDeltas.append(trial.delta)
                reversalRounds.append(trials.count - 1)
            }
            lastDirection = direction
            let step = reversalDeltas.count < 2 ? 1.5 : 1.2
            next = direction == .down ? trial.delta / step : trial.delta * step
            next = min(max(next, Self.floorDelta), ceiling)
        }

        if reversalDeltas.count < Self.maxReversals, trials.count < Self.maxTrials {
            trials.append(LimitTrial(delta: next, variantFirst: Bool.random(using: &rng), dimension: dimension))
        }
    }

    public var result: LimitResult? {
        guard isFinished else { return nil }
        let basis = reversalDeltas.isEmpty
            ? trials.suffix(Self.pinnedWindow).map(\.delta)
            : Array(reversalDeltas.suffix(Self.pinnedWindow))
        let threshold = exp(basis.map { log($0) }.reduce(0, +) / Double(basis.count))
        let lastDeltas = trials.suffix(Self.pinnedWindow).map(\.delta)
        let pinnable = lastDeltas.count == Self.pinnedWindow
        return LimitResult(
            threshold: threshold, dimension: dimension, trials: trials.count, reversals: reversals,
            hitCeiling: pinnable && lastDeltas.allSatisfy { $0 >= ceiling * (1 - 1e-9) },
            hitFloor: pinnable && lastDeltas.allSatisfy { $0 <= Self.floorDelta * (1 + 1e-9) },
            deltas: trials.map(\.delta), reversalRounds: reversalRounds)
    }
}

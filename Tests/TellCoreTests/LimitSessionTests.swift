import XCTest
@testable import TellCore

final class LimitSessionTests: XCTestCase {
    private let spring = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)

    private func make(
        _ dimension: LimitDimension, reference: MotionSpec? = nil, seed: UInt64 = 1
    ) throws -> (LimitSession, SeededGenerator) {
        var rng = SeededGenerator(seed: seed)
        let session = try LimitSession(reference: reference ?? spring, dimension: dimension, using: &rng)
        return (session, rng)
    }

    /// The answer a person gives to "which was quicker" or "which was bouncier", read from the two specs alone.
    private func answerFor(_ session: LimitSession, correct: Bool) -> Bool {
        guard let trial = session.current else { return true }
        let (first, second) = session.specs(for: trial)
        let firstIsMore: Bool
        switch (first, second) {
        case let (.spring(r1, z1), .spring(r2, z2)):
            firstIsMore = session.dimension == .duration ? r1 < r2 : z1 < z2
        default:
            firstIsMore = first.settlingDuration < second.settlingDuration
        }
        return correct ? firstIsMore : !firstIsMore
    }

    private func run(
        _ session: inout LimitSession, _ rng: inout SeededGenerator, until count: Int = 1000, _ plan: (Int) -> Bool
    ) {
        var index = 0
        while !session.isFinished, index < count {
            session.answer(firstWasMore: answerFor(session, correct: plan(index)), using: &rng)
            index += 1
        }
    }

    // MARK: Setup

    func testDurationStartsAtFortyPercentAndVariantIsSlower() throws {
        let (session, _) = try make(.duration)
        let trial = try XCTUnwrap(session.current)
        XCTAssertEqual(trial.delta, 0.40)
        let (first, second) = session.specs(for: trial)
        let variant = trial.variantFirst ? first : second
        let reference = trial.variantFirst ? second : first
        XCTAssertEqual(reference, spring)
        XCTAssertEqual(variant, spring.scaled(time: 1.4))
    }

    func testBounceStartsAtThirtyPercentAndVariantBouncesMore() throws {
        let (session, _) = try make(.bounce)
        let trial = try XCTUnwrap(session.current)
        XCTAssertEqual(trial.delta, 0.30)
        let (first, second) = session.specs(for: trial)
        let variant = trial.variantFirst ? first : second
        let reference = trial.variantFirst ? second : first
        XCTAssertEqual(reference, spring)
        assertSpring(variant, response: 0.35, ratio: 0.5)
    }

    func testBounceNeedsASpring() {
        var rng = SeededGenerator(seed: 1)
        XCTAssertThrowsError(try LimitSession(reference: .linear(duration: 0.3), dimension: .bounce, using: &rng)) {
            XCTAssertEqual($0 as? LimitError, .bounceNeedsSpring)
        }
        XCTAssertNoThrow(try LimitSession(reference: .linear(duration: 0.3), dimension: .duration, using: &rng))
    }

    func testBounceWithNoRoomToVaryThrows() {
        var rng = SeededGenerator(seed: 1)
        XCTAssertThrowsError(try LimitSession(
            reference: .spring(response: 0.3, dampingRatio: 0.05), dimension: .bounce, using: &rng)) {
            XCTAssertEqual($0 as? LimitError, .noRoomForMoreBounce)
        }
    }

    func testVariantPositionIsRandomised() throws {
        var firsts = 0
        for seed in 0..<200 {
            let (session, _) = try make(.duration, seed: UInt64(seed))
            if session.current?.variantFirst == true { firsts += 1 }
        }
        XCTAssertEqual(Double(firsts) / 200, 0.5, accuracy: 0.12)
    }

    func testCorrectnessDependsOnTheDimension() {
        XCTAssertEqual(LimitTrial(delta: 0.1, variantFirst: true, dimension: .duration, answeredFirst: true).isCorrect, false)
        XCTAssertEqual(LimitTrial(delta: 0.1, variantFirst: true, dimension: .duration, answeredFirst: false).isCorrect, true)
        XCTAssertEqual(LimitTrial(delta: 0.1, variantFirst: true, dimension: .bounce, answeredFirst: true).isCorrect, true)
        XCTAssertEqual(LimitTrial(delta: 0.1, variantFirst: false, dimension: .bounce, answeredFirst: true).isCorrect, false)
        XCTAssertNil(LimitTrial(delta: 0.1, variantFirst: false, dimension: .bounce, answeredFirst: nil).isCorrect)
    }

    // MARK: Staircase rules

    func testTwoCorrectShrinkOneWrongGrows() throws {
        var (session, rng) = try make(.duration)
        session.answer(firstWasMore: answerFor(session, correct: true), using: &rng)
        XCTAssertEqual(session.current?.delta, 0.40, "One correct answer changes nothing")
        session.answer(firstWasMore: answerFor(session, correct: true), using: &rng)
        XCTAssertEqual(try XCTUnwrap(session.current?.delta), 0.40 / 1.5, accuracy: 1e-12)
        session.answer(firstWasMore: answerFor(session, correct: false), using: &rng)
        XCTAssertEqual(try XCTUnwrap(session.current?.delta), 0.40, accuracy: 1e-12)
        XCTAssertEqual(session.reversals, 1)
        XCTAssertEqual(session.trials.count, 4)
    }

    func testAWrongAnswerResetsTheCorrectStreak() throws {
        var (session, rng) = try make(.duration)
        session.answer(firstWasMore: answerFor(session, correct: true), using: &rng)
        session.answer(firstWasMore: answerFor(session, correct: false), using: &rng)
        session.answer(firstWasMore: answerFor(session, correct: true), using: &rng)
        XCTAssertEqual(try XCTUnwrap(session.current?.delta), 0.6, accuracy: 1e-12, "One correct after a wrong is not two in a row")
    }

    func testStepSizeDropsToOnePointTwoAfterTheSecondReversal() throws {
        var (session, rng) = try make(.duration)
        // Correct, correct, wrong repeating: 0.4 down to 0.2667, back to 0.4, then 1.2 steps.
        run(&session, &rng) { $0 % 3 != 2 }
        let deltas = session.trials.map(\.delta)
        let down15 = 0.4 / 1.5
        let down12 = 0.4 / 1.2
        let expected = [0.4, 0.4, down15, 0.4, 0.4, down12, 0.4, 0.4, down12, 0.4, 0.4, down12, 0.4, 0.4]
        XCTAssertEqual(deltas.count, expected.count)
        for (actual, wanted) in zip(deltas, expected) { XCTAssertEqual(actual, wanted, accuracy: 1e-12) }
    }

    func testStopsAfterEightReversalsAndAveragesTheLastSix() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng) { $0 % 3 != 2 }
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.reversals, 8)
        XCTAssertNil(session.current)
        let result = try XCTUnwrap(session.result)
        XCTAssertEqual(result.reversals, 8)
        XCTAssertEqual(result.trials, 14)
        // Reversals fall at 0.2667, 0.4, 0.3333, 0.4, 0.3333, 0.4, 0.3333, 0.4; the last six average to sqrt(0.4 * 0.3333).
        XCTAssertEqual(result.threshold, (0.4 * (0.4 / 1.2)).squareRoot(), accuracy: 1e-12)
        XCTAssertFalse(result.hitCeiling)
        XCTAssertFalse(result.hitFloor)
        XCTAssertEqual(result.dimension, .duration)
    }

    func testAnswersAfterTheEndAreIgnored() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng) { $0 % 3 != 2 }
        let before = session
        session.answer(firstWasMore: true, using: &rng)
        XCTAssertEqual(session, before)
    }

    func testResultIsNilUntilFinished() throws {
        var (session, rng) = try make(.duration)
        XCTAssertNil(session.result)
        session.answer(firstWasMore: true, using: &rng)
        XCTAssertNil(session.result)
    }

    func testAlwaysCorrectStopsAtTheFloorAfterEightRightAnswersThere() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng) { _ in true }
        let result = try XCTUnwrap(session.result)
        XCTAssertEqual(result.trials, 22 + LimitSession.floorRun, "22 answers walk 0.40 down to the floor, then 8 more there")
        XCTAssertEqual(session.trials.suffix(LimitSession.floorRun).map(\.delta), Array(repeating: 0.005, count: 8))
        XCTAssertEqual(result.reversals, 0)
        XCTAssertEqual(result.threshold, 0.005, accuracy: 1e-12)
        XCTAssertTrue(result.hitFloor)
        XCTAssertFalse(result.hitCeiling)
        XCTAssertEqual(session.trials.map(\.delta).min() ?? 0, 0.005, accuracy: 1e-12)
    }

    func testAlwaysWrongStopsAtTheCeilingAfterFiveWrongAnswersThere() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng) { _ in false }
        let result = try XCTUnwrap(session.result)
        XCTAssertEqual(result.trials, 3 + LimitSession.ceilingRun, "0.40, 0.60 and 0.90 climb to the ceiling, then 5 wrong there")
        XCTAssertEqual(result.threshold, 1.0, accuracy: 1e-12)
        XCTAssertTrue(result.hitCeiling)
        XCTAssertFalse(result.hitFloor)
        XCTAssertLessThanOrEqual(session.trials.map(\.delta).max() ?? 0, 1.0)
    }

    func testAFewRightAnswersAtTheFloorDoNotEndTheTest() throws {
        var (session, rng) = try make(.duration)
        // 22 right answers reach the floor; 7 more there is one short of the stop.
        run(&session, &rng, until: 22 + LimitSession.floorRun - 1) { _ in true }
        XCTAssertFalse(session.isFinished)
        // A wrong answer at the floor lifts the change off the floor and the count with it.
        run(&session, &rng, until: 1) { _ in false }
        XCTAssertFalse(session.isFinished)
        XCTAssertGreaterThan(session.current?.delta ?? 0, 0.005)
    }

    func testAMissedWrongRunAtTheCeilingDoesNotEndTheTest() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng, until: 3 + LimitSession.ceilingRun - 1) { _ in false }
        XCTAssertFalse(session.isFinished)
        run(&session, &rng, until: 1) { _ in true }
        run(&session, &rng, until: 1) { _ in false }
        XCTAssertFalse(session.isFinished)
    }

    func testBounceCeilingKeepsDampingRatioAtOrAboveFivePercent() throws {
        var (session, rng) = try make(.bounce)
        run(&session, &rng) { _ in false }
        let result = try XCTUnwrap(session.result)
        XCTAssertTrue(result.hitCeiling)
        XCTAssertLessThan(result.trials, LimitSession.maxTrials)
        XCTAssertEqual(result.threshold, 0.75, accuracy: 1e-12, "0.8 - 0.05")
        for trial in session.trials {
            let (first, second) = session.specs(for: trial)
            for spec in [first, second] {
                guard case let .spring(_, ratio) = spec else { return XCTFail("Expected springs") }
                XCTAssertGreaterThanOrEqual(ratio, 0.05 - 1e-12)
            }
        }
    }

    func testBounceStartIsClampedWhenTheCeilingIsLow() throws {
        let (session, _) = try make(.bounce, reference: .spring(response: 0.3, dampingRatio: 0.2))
        XCTAssertEqual(try XCTUnwrap(session.current?.delta), 0.15, accuracy: 1e-12)
    }

    func testSessionIsCodable() throws {
        var (session, rng) = try make(.duration)
        run(&session, &rng, until: 5) { _ in true }
        let decoded = try JSONDecoder().decode(LimitSession.self, from: JSONEncoder().encode(session))
        XCTAssertEqual(decoded, session)
    }

    // MARK: Simulated observer

    /// Probability correct is 50% at delta 0, and 70.7% at the true threshold, where a two-down one-up staircase settles.
    private func probabilityCorrect(delta: Double, threshold: Double) -> Double {
        let c = -log(1 - 0.4142)
        return 0.5 + 0.5 * (1 - exp(-c * pow(delta / threshold, 2)))
    }

    private func estimate(dimension: LimitDimension, reference: MotionSpec, seed: UInt64) throws -> Double {
        var observer = SeededGenerator(seed: seed &* 7919 &+ 13)
        var rng = SeededGenerator(seed: seed)
        var session = try LimitSession(reference: reference, dimension: dimension, using: &rng)
        while let trial = session.current {
            let correct = Double.random(in: 0..<1, using: &observer) < probabilityCorrect(delta: trial.delta, threshold: 0.10)
            session.answer(firstWasMore: answerFor(session, correct: correct), using: &rng)
        }
        return try XCTUnwrap(session.result).threshold
    }

    func testSimulatedObserverConvergesOnDurationThreshold() throws {
        var estimates: [Double] = []
        for seed in 0..<400 { estimates.append(try estimate(dimension: .duration, reference: spring, seed: UInt64(seed))) }
        estimates.sort()
        let median = (estimates[199] + estimates[200]) / 2
        XCTAssertGreaterThan(median, 0.07)
        XCTAssertLessThan(median, 0.14)
    }

    func testSimulatedObserverConvergesOnBounceThreshold() throws {
        var estimates: [Double] = []
        for seed in 0..<400 { estimates.append(try estimate(dimension: .bounce, reference: spring, seed: UInt64(seed))) }
        estimates.sort()
        let median = (estimates[199] + estimates[200]) / 2
        XCTAssertGreaterThan(median, 0.07)
        XCTAssertLessThan(median, 0.14)
    }

    // MARK: Staircase history

    func testResultKeepsEveryDeltaAndWhereTheStaircaseTurned() throws {
        var (session, rng) = try make(.duration, seed: 7)
        run(&session, &rng) { $0 % 5 != 4 }
        let result = try XCTUnwrap(session.result)
        XCTAssertEqual(result.deltas, session.trials.map(\.delta))
        XCTAssertEqual(result.deltas.count, result.trials)
        XCTAssertEqual(result.reversalRounds.count, result.reversals)
        XCTAssertEqual(result.reversalRounds, result.reversalRounds.sorted())
        XCTAssertTrue(result.reversalRounds.allSatisfy { result.deltas.indices.contains($0) })
    }

    func testResultFromAnOlderLogbookDecodesWithoutHistory() throws {
        let json = #"{"threshold":0.09,"dimension":"duration","trials":20,"reversals":8,"hitCeiling":false,"hitFloor":false}"#
        let result = try JSONDecoder().decode(LimitResult.self, from: Data(json.utf8))
        XCTAssertEqual(result.deltas, [])
        XCTAssertEqual(result.reversalRounds, [])
        let again = try JSONDecoder().decode(LimitResult.self, from: JSONEncoder().encode(result))
        XCTAssertEqual(again, result)
    }
}

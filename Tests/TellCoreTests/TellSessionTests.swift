import XCTest
@testable import TellCore

final class TellSessionTests: XCTestCase {
    private let a = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
    private let b = MotionSpec.spring(response: 0.30, dampingRatio: 0.8)

    private func session(rounds: Int = 12, seed: UInt64 = 1) -> TellSession {
        var rng = SeededGenerator(seed: seed)
        return TellSession(a: a, b: b, rounds: rounds, using: &rng)
    }

    /// What the answer should be, read the way the UI reads it: X resolves to A's spec or B's.
    private func xIsA(_ s: TellSession) -> Bool { s.spec(for: .x) == a }

    private func playAndAnswer(_ s: inout TellSession, correctly: Bool, seconds: Double = 1) throws {
        s.recordPlay(.a)
        s.recordPlay(.b)
        s.recordPlay(.x)
        let truth = xIsA(s)
        try s.answer(xIsA: correctly ? truth : !truth, after: seconds)
    }

    func testStartsAtTheFirstTrial() {
        let s = session()
        XCTAssertEqual(s.currentIndex, 0)
        XCTAssertFalse(s.isFinished)
        XCTAssertFalse(s.canAnswer)
        XCTAssertNil(s.result)
        XCTAssertEqual(s.spec(for: .a), a)
        XCTAssertEqual(s.spec(for: .b), b)
        XCTAssertTrue([a, b].contains(s.spec(for: .x)))
    }

    func testCannotAnswerBeforeXIsPlayed() {
        var s = session()
        XCTAssertThrowsError(try s.answer(xIsA: true, after: 1)) { XCTAssertEqual($0 as? TellError, .xNotPlayed) }
        s.recordPlay(.a)
        s.recordPlay(.b)
        XCTAssertFalse(s.canAnswer)
        XCTAssertThrowsError(try s.answer(xIsA: true, after: 1))
        XCTAssertEqual(s.currentIndex, 0)
        s.recordPlay(.x)
        XCTAssertTrue(s.canAnswer)
        XCTAssertNoThrow(try s.answer(xIsA: true, after: 1))
        XCTAssertEqual(s.currentIndex, 1)
        XCTAssertFalse(s.canAnswer, "The next trial starts with no plays")
    }

    func testVoidedPlayDoesNotCount() {
        var s = session()
        s.recordPlay(.x)
        s.voidLastPlay(.x)
        XCTAssertFalse(s.canAnswer)
        s.recordPlay(.x)
        s.recordPlay(.x)
        s.voidLastPlay(.x)
        XCTAssertTrue(s.canAnswer)
        s.voidLastPlay(.x)
        XCTAssertFalse(s.canAnswer)
        s.voidLastPlay(.x)
        XCTAssertFalse(s.canAnswer, "Voiding with nothing played stays at zero")
        s.voidLastPlay(.a)
        s.recordPlay(.x)
        XCTAssertTrue(s.canAnswer)
    }

    func testRejectsAnInvalidAnswerTime() {
        var s = session()
        s.recordPlay(.x)
        XCTAssertThrowsError(try s.answer(xIsA: true, after: -1)) { XCTAssertEqual($0 as? TellError, .invalidTime) }
        XCTAssertThrowsError(try s.answer(xIsA: true, after: .nan))
        XCTAssertEqual(s.currentIndex, 0)
    }

    func testPerfectObserverFinishesWithAFullScore() throws {
        var s = session()
        for index in 0..<12 {
            XCTAssertEqual(s.currentIndex, index)
            XCTAssertNil(s.result)
            try playAndAnswer(&s, correctly: true, seconds: Double(index + 1))
        }
        XCTAssertTrue(s.isFinished)
        XCTAssertFalse(s.canAnswer)
        let result = try XCTUnwrap(s.result)
        XCTAssertEqual(result.correct, 12)
        XCTAssertEqual(result.rounds, 12)
        XCTAssertEqual(result.pValue, 1.0 / 4096, accuracy: 1e-15)
        XCTAssertEqual(result.verdict, .canTell)
        XCTAssertEqual(result.gap, GapAnalysis.gap(a, b))
        XCTAssertEqual(result.medianAnswerSeconds, 6.5, accuracy: 1e-12)
    }

    func testAlwaysWrongObserverScoresZero() throws {
        var s = session()
        for _ in 0..<12 { try playAndAnswer(&s, correctly: false) }
        let result = try XCTUnwrap(s.result)
        XCTAssertEqual(result.correct, 0)
        XCTAssertEqual(result.pValue, 1)
        XCTAssertEqual(result.verdict, .guessing)
    }

    func testNothingCanBeDoneToAFinishedSession() throws {
        var s = session(rounds: 12)
        for _ in 0..<12 { try playAndAnswer(&s, correctly: true) }
        XCTAssertThrowsError(try s.answer(xIsA: true, after: 1)) { XCTAssertEqual($0 as? TellError, .finished) }
        let before = s
        s.recordPlay(.x)
        s.voidLastPlay(.x)
        XCTAssertEqual(s, before)
        XCTAssertEqual(s.currentIndex, 12)
    }

    func testUndoStepsBackAndClearsTheAnswer() throws {
        var s = session()
        XCTAssertFalse(s.undoLastAnswer(), "Nothing to undo at trial 0")
        try playAndAnswer(&s, correctly: true)
        try playAndAnswer(&s, correctly: true)
        XCTAssertEqual(s.currentIndex, 2)
        XCTAssertTrue(s.undoLastAnswer())
        XCTAssertEqual(s.currentIndex, 1)
        XCTAssertTrue(s.canAnswer, "The undone trial keeps its plays, so X is still available")
        XCTAssertTrue(s.undoLastAnswer())
        XCTAssertEqual(s.currentIndex, 0)
        XCTAssertFalse(s.undoLastAnswer())
    }

    func testUndoAfterFinishingReopensTheLastTrialAndChangesTheScore() throws {
        var s = session()
        for _ in 0..<12 { try playAndAnswer(&s, correctly: true) }
        XCTAssertEqual(s.result?.correct, 12)
        XCTAssertTrue(s.undoLastAnswer())
        XCTAssertFalse(s.isFinished)
        XCTAssertNil(s.result)
        XCTAssertEqual(s.currentIndex, 11)
        let truth = xIsA(s)
        try s.answer(xIsA: !truth, after: 2)
        XCTAssertEqual(s.result?.correct, 11)
        XCTAssertEqual(s.result?.pValue ?? 0, 13.0 / 4096, accuracy: 1e-15)
    }

    func testSameSeedGivesTheSameSession() {
        XCTAssertEqual(session(seed: 5), session(seed: 5))
        XCTAssertNotEqual(session(seed: 5), session(seed: 6))
    }

    func testXIsAIsAFairCoinOverTenThousandTrials() throws {
        var aCount = 0
        var total = 0
        for seed in 0..<417 {
            var s = session(rounds: 24, seed: UInt64(seed))
            while !s.isFinished {
                if xIsA(s) { aCount += 1 }
                total += 1
                try playAndAnswer(&s, correctly: true)
            }
        }
        XCTAssertGreaterThanOrEqual(total, 10_000)
        XCTAssertEqual(Double(aCount) / Double(total), 0.5, accuracy: 0.02)
    }

    func testTrialsAreIndependentCoins() throws {
        // A fair independent coin repeats its previous value about half the time.
        var repeats = 0
        var pairs = 0
        for seed in 0..<200 {
            var s = session(rounds: 24, seed: UInt64(seed))
            var previous: Bool?
            while !s.isFinished {
                let current = xIsA(s)
                if let previous { pairs += 1; if previous == current { repeats += 1 } }
                previous = current
                try playAndAnswer(&s, correctly: true)
            }
        }
        XCTAssertEqual(Double(repeats) / Double(pairs), 0.5, accuracy: 0.05)
    }

    func testCorrectnessIsOnlyInTheCodableOutput() throws {
        var s = session()
        let key = "\"xIsA\""
        let json = String(decoding: try JSONEncoder().encode(s), as: UTF8.self)
        XCTAssertEqual(json.components(separatedBy: key).count - 1, 12, "One xIsA per trial, and nowhere else")
        // Nothing on the public surface of an unfinished session reports a score.
        try playAndAnswer(&s, correctly: true)
        XCTAssertNil(s.result)
        let decoded = try JSONDecoder().decode(TellSession.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(decoded, s)
        XCTAssertEqual(xIsA(decoded), xIsA(s))
    }

    func testResultKeepsEachRoundsOutcomeInOrder() throws {
        var s = session()
        let pattern = [true, false, true, true, false, false, true, true, true, false, true, true]
        for correct in pattern { try playAndAnswer(&s, correctly: correct) }
        XCTAssertEqual(s.result?.outcomes, pattern)
        XCTAssertEqual(s.result?.correct, pattern.filter { $0 }.count)
    }

    func testResultWrittenBeforeOutcomesWereKeptStillDecodes() throws {
        var s = session()
        for _ in 0..<12 { try playAndAnswer(&s, correctly: true) }
        let result = try XCTUnwrap(s.result)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(result)) as? [String: Any])
        object["outcomes"] = nil
        let old = try JSONDecoder().decode(TellResult.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(old.outcomes, [])
        XCTAssertEqual(old.correct, 12)
        XCTAssertEqual(try JSONDecoder().decode(TellResult.self, from: JSONEncoder().encode(result)), result)
    }
}

import XCTest
@testable import TellCore

final class ResultTextTests: XCTestCase {
    private func tellResult(correct: Int, verdict: Verdict, gap: Gap = Gap(maxDifference: 0.094, time: 0.1, window: 0.6)) -> TellResult {
        TellResult(
            correct: correct, rounds: 12, pValue: Stats.binomialTail(correct: correct, of: 12),
            verdict: verdict, gap: gap, medianAnswerSeconds: 2)
    }

    func testTellCanTell() {
        let text = ResultText.tell(
            tellResult(correct: 11, verdict: .canTell),
            a: ".spring(response: 0.35, dampingFraction: 0.8)",
            b: ".spring(response: 0.30, dampingFraction: 0.8)", refreshRate: 160)
        XCTAssertEqual(text, """
        Tell: blind test, 12 rounds
        A  .spring(response: 0.35, dampingFraction: 0.8)
        B  .spring(response: 0.30, dampingFraction: 0.8)
        11 of 12 correct, p = 0.003. You can tell. For you, on this display, these two are different motions.
        Largest gap 75 pt · 9.4% of the travel, at 100 ms.
        160 Hz display.
        """)
    }

    func testTheGapIsReportedAgainstTheTravelTheTestUsed() {
        let result = tellResult(correct: 11, verdict: .canTell)
        XCTAssertTrue(ResultText.tell(result, a: "a", b: "b", travel: 500, refreshRate: 60).contains("Largest gap 47 pt · 9.4% of the travel, at 100 ms."))
        XCTAssertEqual(ResultText.gapLine(Gap(maxDifference: 0.096, time: 0.098, window: 0.5), travel: 800), "77 pt · 9.6% of the travel, at 98 ms")
        XCTAssertEqual(ResultText.gapLine(Gap(maxDifference: 0.001, time: 0.05, window: 0.5), travel: 800), "<1 pt · 0.1% of the travel, at 50 ms")
    }

    func testTheNoteAfterTheVerdict() {
        XCTAssertEqual(ResultText.verdictNote(.canTell, rounds: 12), "For you, on this display, these two are different motions.")
        XCTAssertEqual(ResultText.verdictNote(.guessing, rounds: 12), "Over 12 rounds, on this display, you could not tell these two apart.")
        XCTAssertEqual(ResultText.verdictNote(.guessing, rounds: 24), "Over 24 rounds, on this display, you could not tell these two apart.")
        XCTAssertEqual(ResultText.verdictNote(.tooClose, rounds: 12), "Run it again with 24 rounds to settle it.")
        XCTAssertEqual(ResultText.verdictNote(.tooClose, rounds: 24), "Even 24 rounds did not settle it.")
        let copy = ResultText.tell(tellResult(correct: 6, verdict: .guessing), a: "A", b: "B", refreshRate: 60)
        XCTAssertTrue(copy.contains("You were guessing. Over 12 rounds, on this display, you could not tell these two apart."))
    }

    func testTellTooCloseAndGuessing() {
        XCTAssertEqual(ResultText.tell(tellResult(correct: 9, verdict: .tooClose), a: "A", b: "B", refreshRate: 160), """
        Tell: blind test, 12 rounds
        A  A
        B  B
        9 of 12 correct, p = 0.073. Too close to call. Run it again with 24 rounds to settle it.
        Largest gap 75 pt · 9.4% of the travel, at 100 ms.
        160 Hz display.
        """)
        XCTAssertEqual(ResultText.tell(tellResult(correct: 6, verdict: .guessing), a: "A", b: "B", refreshRate: 160), """
        Tell: blind test, 12 rounds
        A  A
        B  B
        6 of 12 correct, p = 0.613. You were guessing. Over 12 rounds, on this display, you could not tell these two apart.
        Largest gap 75 pt · 9.4% of the travel, at 100 ms.
        160 Hz display.
        """)
    }

    func testTellAllCorrectAndIdenticalSpecs() {
        let result = tellResult(correct: 12, verdict: .canTell, gap: Gap(maxDifference: 0, time: 0, window: 0.5))
        XCTAssertEqual(ResultText.tell(result, a: "x", b: "x", refreshRate: 120), """
        Tell: blind test, 12 rounds
        A  x
        B  x
        12 of 12 correct, p = < 0.001. You can tell. For you, on this display, these two are different motions.
        The two never differ.
        120 Hz display.
        """)
    }

    func testLimitDuration() {
        let result = LimitResult(threshold: 0.09, dimension: .duration, trials: 22, reversals: 8, hitCeiling: false, hitFloor: false)
        XCTAssertEqual(
            ResultText.limit(result, reference: .linear(duration: 0.3), referenceText: "linear 300ms", refreshRate: 120), """
            Limit: smallest change you can feel, duration
            linear 300ms
            You can feel 9.0% in duration. A settles in 300 ms. You notice a 27 ms change (9.0%).
            22 trials, 8 turns, 120 Hz display.
            """)
    }

    func testLimitBounce() {
        let result = LimitResult(threshold: 0.1234, dimension: .bounce, trials: 30, reversals: 8, hitCeiling: false, hitFloor: false)
        let reference = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
        XCTAssertEqual(ResultText.limit(result, reference: reference, refreshRate: 60), """
        Limit: smallest change you can feel, bounce
        .spring(response: 0.35, dampingFraction: 0.8)
        You can feel 12% in bounce. A has damping 0.80. You notice a change to 0.68 (12%).
        30 trials, 8 turns, 60 Hz display.
        """)
    }

    func testTheCopiedTellResultNamesTheDisplayRate() {
        let text = ResultText.tell(tellResult(correct: 11, verdict: .canTell), a: "a", b: "b", refreshRate: 119.88)
        XCTAssertTrue(text.hasSuffix("\n120 Hz display."), text)
    }

    func testLimitHeadlineIsOneSentenceForTheResultTheLogbookAndTheCard() {
        let reference = MotionSpec.linear(duration: 0.3)
        func headline(_ threshold: Double, floor: Bool = false, ceiling: Bool = false) -> String {
            ResultText.limitHeadline(
                LimitResult(threshold: threshold, dimension: .duration, trials: 30, reversals: 8, hitCeiling: ceiling, hitFloor: floor),
                reference: reference)
        }
        XCTAssertEqual(headline(0.109), "You can feel 11%")
        XCTAssertEqual(headline(0.089), "You can feel 8.9%")
        XCTAssertEqual(headline(0.005, floor: true), "Below 0.5%")
        XCTAssertEqual(headline(1, ceiling: true), "Not felt at 100%")
    }

    func testLimitPinnedResults() {
        let reference = MotionSpec.linear(duration: 0.3)
        let floor = LimitResult(threshold: 0.005, dimension: .duration, trials: 40, reversals: 0, hitCeiling: false, hitFloor: true)
        XCTAssertTrue(ResultText.limit(floor, reference: reference, refreshRate: 60)
            .contains("Below 0.5% in duration. You were right at every size this test can make. At 300 ms, 0.5% is 2 ms. The last rounds were at the smallest change Tell can make."))
        let ceiling = LimitResult(threshold: 1, dimension: .duration, trials: 40, reversals: 0, hitCeiling: true, hitFloor: false)
        XCTAssertTrue(ResultText.limit(ceiling, reference: reference, refreshRate: 60)
            .contains("Not felt at 100% in duration. Even double the duration went unnoticed. Try a longer animation, or run the blind test on two specs you believe differ. The last rounds were at the largest change Tell can make."))
        let bounceCeiling = LimitResult(threshold: 0.75, dimension: .bounce, trials: 40, reversals: 0, hitCeiling: true, hitFloor: false)
        XCTAssertTrue(ResultText.limit(bounceCeiling, reference: .spring(response: 0.3, dampingRatio: 0.8), refreshRate: 60)
            .contains("Not felt at 75% in bounce."))
    }

    func testLimitUsesOnePrecisionEverywhere() {
        let reference = MotionSpec.linear(duration: 0.3)
        func text(_ threshold: Double) -> String {
            ResultText.limit(
                LimitResult(threshold: threshold, dimension: .duration, trials: 22, reversals: 8, hitCeiling: false, hitFloor: false),
                reference: reference, refreshRate: 60)
        }
        XCTAssertTrue(text(0.084).contains("You can feel 8.4% in duration. A settles in 300 ms. You notice a 25 ms change (8.4%)."))
        XCTAssertTrue(text(0.109).contains("You can feel 11% in duration. A settles in 300 ms. You notice a 33 ms change (11%)."))
        XCTAssertTrue(text(0.12).contains("You can feel 12% in duration."))
    }

    func testNumbersIgnoreTheCurrentLocale() {
        // The formatter is pinned to en_US_POSIX, so the decimal separator is always a point.
        let text = ResultText.tell(tellResult(correct: 11, verdict: .canTell), a: "a", b: "b", refreshRate: 60)
        XCTAssertTrue(text.contains("9.4%"))
        XCTAssertTrue(text.contains("p = 0.003"))
    }

    func testPlainChancePicksTheDenominator() {
        XCTAssertEqual(ResultText.plainChance(0.613), "Pure guessing does this well 61 times in 100.")
        XCTAssertEqual(ResultText.plainChance(0.073), "Pure guessing does this well 7 times in 100.")
        XCTAssertEqual(ResultText.plainChance(0.003), "Pure guessing does this well 3 times in 1,000.")
        XCTAssertEqual(ResultText.plainChance(0.0002), "Pure guessing does this well 2 times in 10,000.")
    }

    func testPlainChanceEdges() {
        XCTAssertEqual(ResultText.plainChance(0.01), "Pure guessing does this well 1 time in 100.")
        XCTAssertEqual(ResultText.plainChance(0.001), "Pure guessing does this well 1 time in 1,000.")
        XCTAssertEqual(ResultText.plainChance(0.00005), "Pure guessing does this well 1 time in 10,000.")
        XCTAssertEqual(ResultText.plainChance(0.00004), "Pure guessing does this well fewer than 1 time in 10,000.")
        XCTAssertEqual(ResultText.plainChance(1), "Pure guessing does this well 100 times in 100.")
        // The 12 of 12 case from the Reveal mockup: 0.5^12 is about 0.00024.
        XCTAssertEqual(ResultText.plainChance(Stats.binomialTail(correct: 12, of: 12)),
                       "Pure guessing does this well 2 times in 10,000.")
    }
}

import XCTest
@testable import TellCore

final class LimitTextTests: XCTestCase {
    private let curve = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.35)
    private let spring = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)

    private func result(
        _ threshold: Double, _ dimension: LimitDimension = .duration, ceiling: Bool = false, floor: Bool = false
    ) -> LimitResult {
        LimitResult(threshold: threshold, dimension: dimension, trials: 20, reversals: 8, hitCeiling: ceiling, hitFloor: floor)
    }

    func testDurationSentencesComeFromTheResult() {
        let summary = LimitText.summary(result(0.089), reference: curve)
        XCTAssertEqual(summary.outcome, .measured)
        XCTAssertEqual(summary.headline, "You can feel 8.9%")
        XCTAssertEqual(summary.detail, "A settles in 350 ms. You notice a 31 ms change (8.9%).")
        XCTAssertEqual(summary.thresholdCell, "8.9%")
        XCTAssertEqual(summary.millisecondsCell, "31 ms")
        XCTAssertEqual(summary.thresholdLabel, "8.9%")
    }

    func testPercentKeepsOneDecimalBelowTenAndNoneFromTen() {
        XCTAssertEqual(LimitText.percentText(0.007), "0.7%")
        XCTAssertEqual(LimitText.percentText(0.089), "8.9%")
        XCTAssertEqual(LimitText.percentText(0.0996), "10%", "9.96 rounds to 10.0, which is shown whole")
        XCTAssertEqual(LimitText.percentText(0.109), "11%")
        XCTAssertEqual(LimitText.percentText(1.0), "100%")
    }

    func testHeadlineAndTableAgreeOnTheNumber() {
        let summary = LimitText.summary(result(0.109), reference: curve)
        XCTAssertEqual(summary.headline, "You can feel 11%")
        XCTAssertEqual(summary.thresholdValue, "11")
        XCTAssertEqual(summary.thresholdCell, "11%")
        XCTAssertEqual(summary.thresholdLabel, "11%")
        XCTAssertEqual(summary.detail, "A settles in 350 ms. You notice a 38 ms change (11%).")
    }

    func testFloorSaysYouWereRightAtEverySizeAndGivesTheMilliseconds() {
        let summary = LimitText.summary(result(0.005, floor: true), reference: curve)
        XCTAssertEqual(summary.outcome, .floor)
        XCTAssertEqual(summary.headline, "Below 0.5%")
        XCTAssertEqual(summary.detail, "You were right at every size this test can make. At 350 ms, 0.5% is 2 ms.")
        XCTAssertEqual(summary.stopped, "Ended at the floor. You were right eight times in a row at the smallest change Tell can make.")
        XCTAssertNil(summary.millisecondsCell)
    }

    func testFloorOnBounceGivesTheDamping() {
        let summary = LimitText.summary(result(0.005, .bounce, floor: true), reference: spring)
        XCTAssertEqual(summary.detail, "You were right at every size this test can make. At damping 0.80, 0.5% is 0.005.")
    }

    func testCeilingSaysWhatTheLargestChangeWasAndWhatToDoNext() {
        let summary = LimitText.summary(result(1.0, ceiling: true), reference: curve)
        XCTAssertEqual(summary.outcome, .ceiling)
        XCTAssertEqual(summary.headline, "Not felt at 100%")
        XCTAssertEqual(
            summary.detail,
            "Even double the duration went unnoticed. Try a longer animation, or run the blind test on two specs you believe differ.")
        XCTAssertEqual(summary.stopped, "Ended at the ceiling. You were wrong five times in a row at the largest change Tell can make.")
        XCTAssertNil(summary.millisecondsCell)
        let bounce = LimitText.summary(result(0.75, .bounce, ceiling: true), reference: spring)
        XCTAssertEqual(bounce.headline, "Not felt at 75%")
    }

    func testAResultThatRanAllTheRoundsDoesNotClaimToHaveStoppedEarly() {
        let full = LimitResult(threshold: 1, dimension: .duration, trials: LimitSession.maxTrials, reversals: 0, hitCeiling: true, hitFloor: false)
        XCTAssertEqual(LimitText.summary(full, reference: curve).stopped, "The last rounds were at the largest change Tell can make.")
        XCTAssertNil(LimitText.summary(result(0.089), reference: curve).stopped)
    }

    func testSmallestTriedIsTheSmallestChangePresentedFormattedLikeTheThreshold() {
        func run(_ deltas: [Double], _ threshold: Double, floor: Bool = false, ceiling: Bool = false) -> LimitSummary {
            let result = LimitResult(
                threshold: threshold, dimension: .duration, trials: deltas.count, reversals: 4, hitCeiling: ceiling, hitFloor: floor,
                deltas: deltas)
            return LimitText.summary(result, reference: curve)
        }
        let normal = run([0.4, 0.267, 0.12, 0.06, 0.089, 0.06], 0.089)
        XCTAssertEqual(normal.smallestTriedCell, "6.0%")
        XCTAssertEqual(normal.smallestTriedValue, "6.0")
        XCTAssertEqual(normal.smallestTriedUnit, "%")
        let floor = run([0.4, 0.1, 0.005, 0.005], 0.005, floor: true)
        XCTAssertEqual(floor.smallestTriedCell, "0.5%")
        let ceiling = run([0.4, 0.8, 1.0, 1.0], 1.0, ceiling: true)
        XCTAssertEqual(ceiling.smallestTriedCell, "40%")
        let wide = run([0.109, 0.2], 0.109)
        XCTAssertEqual(wide.smallestTriedValue, "11")
    }

    func testSmallestTriedIsADashWhenTheStepsWereNotKept() {
        let summary = LimitText.summary(result(0.089), reference: curve)
        XCTAssertEqual(summary.smallestTriedCell, "\u{2013}")
        XCTAssertEqual(summary.smallestTriedValue, "\u{2013}")
        XCTAssertEqual(summary.smallestTriedUnit, "")
    }

    func testBounceHasNoMillisecondsAndNamesTheDampingItCameFrom() {
        let summary = LimitText.summary(result(0.12, .bounce), reference: spring)
        XCTAssertEqual(summary.headline, "You can feel 12%")
        XCTAssertEqual(summary.detail, "A has damping 0.80. You notice a change to 0.68 (12%).")
        XCTAssertEqual(LimitText.summary(result(0.18, .bounce), reference: spring).detail, "A has damping 0.80. You notice a change to 0.62 (18%).")
        XCTAssertNil(summary.millisecondsCell)
    }

    func testBounceOnAReferenceThatIsNotASpringHasNoDamping() {
        XCTAssertEqual(LimitText.summary(result(0.12, .bounce), reference: curve).detail, "You notice a 12% change in bounce.")
    }

    // MARK: Staircase

    func testScaleBracketsTheDeltasAndThresholdWithRoundGridlinesAndHalfAStepOfPadding() {
        let scale = StaircaseScale(deltas: [0.40, 0.267, 0.12, 0.06], threshold: 0.089)
        let half = 1.2.squareRoot()
        XCTAssertEqual(scale.lower, 0.05 / half, accuracy: 1e-12)
        XCTAssertEqual(scale.upper, 0.5 * half, accuracy: 1e-12)
        XCTAssertEqual(scale.gridlines, [0.05, 0.1, 0.2, 0.5])
        XCTAssertEqual(scale.position(scale.lower), 0, accuracy: 1e-12)
        XCTAssertEqual(scale.position(scale.upper), 1, accuracy: 1e-12)
        XCTAssertTrue((0.01...0.99).contains(scale.position(0.06)), "the smallest step is off the frame")
        XCTAssertTrue((0.01...0.99).contains(scale.position(0.40)), "the largest step is off the frame")
        XCTAssertEqual(scale.position(sqrt(scale.lower * scale.upper)), 0.5, accuracy: 1e-12, "log scale: the geometric mean is the middle")
    }

    func testScaleNeverCollapsesWhenEveryDeltaIsTheSame() {
        let scale = StaircaseScale(deltas: [0.005, 0.005, 0.005], threshold: 0.005)
        XCTAssertLessThan(scale.lower, scale.upper)
        XCTAssertTrue((0.01...0.99).contains(scale.position(0.005)))
        let top = StaircaseScale(deltas: [1, 1], threshold: 1)
        XCTAssertLessThan(top.lower, top.upper)
        XCTAssertTrue((0.01...0.99).contains(top.position(1)))
    }

    func testScaleWithNoDeltasStillHasARange() {
        let scale = StaircaseScale(deltas: [], threshold: 0.09)
        XCTAssertLessThan(scale.lower, scale.upper)
        XCTAssertTrue((0...1).contains(scale.position(0.09)))
    }

    func testLabelledRoundsAreTheFirstThenEveryFifth() {
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 8), [1, 5])
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 20), [1, 5, 10, 15, 20])
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 40), [1, 5, 10, 15, 20, 25, 30, 35, 40])
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 1), [1])
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 0), [])
    }

    func testStaircaseDescriptionNamesStartEndTurnsAndThreshold() {
        let full = LimitResult(
            threshold: 0.089, dimension: .duration, trials: 4, reversals: 2, hitCeiling: false, hitFloor: false,
            deltas: [0.4, 0.2, 0.1, 0.2], reversalRounds: [2, 3])
        let text = LimitText.staircaseDescription(full, summary: LimitText.summary(full, reference: curve))
        XCTAssertEqual(
            text,
            "Staircase of 4 rounds. It started at 40% and ended at 20%. It turned at rounds 3, 4. Threshold 8.9%.")
        let ceiling = LimitResult(
            threshold: 1, dimension: .duration, trials: 3, reversals: 0, hitCeiling: true, hitFloor: false,
            deltas: [0.4, 0.6, 1.0])
        XCTAssertTrue(
            LimitText.staircaseDescription(ceiling, summary: LimitText.summary(ceiling, reference: curve))
                .hasSuffix("Not felt at 100%."))
    }

    func testStaircaseDescriptionAdmitsMissingHistory() {
        let old = result(0.089)
        let text = LimitText.staircaseDescription(old, summary: LimitText.summary(old, reference: curve))
        XCTAssertEqual(text, "Staircase. The steps were not kept for this test. You can feel 8.9%.")
    }

    func testTheThirdFigureOfADurationTestIsTheChangeInTime() {
        let measured = LimitText.summary(result(0.109), reference: curve)
        XCTAssertEqual([measured.changeLabel, measured.changeValue, measured.changeUnit], ["In time", "38", " ms"])
        XCTAssertTrue(measured.detail.contains("\(measured.changeValue)\(measured.changeUnit) change"), "the table and the sentence give one figure")
        let floor = LimitText.summary(result(0.005, floor: true), reference: curve)
        XCTAssertEqual([floor.changeLabel, floor.changeValue, floor.changeUnit], ["In time", "<2", " ms"])
        let ceiling = LimitText.summary(result(1.0, ceiling: true), reference: curve)
        XCTAssertEqual([ceiling.changeLabel, ceiling.changeValue, ceiling.changeUnit], ["In time", "None", ""])
        let quick = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.05)
        XCTAssertEqual(LimitText.summary(result(0.005, floor: true), reference: quick).changeValue, "<1")
    }

    func testTheThirdFigureOfABounceTestOnASpringIsTheDampingAtTheThreshold() {
        let measured = LimitText.summary(result(0.12, .bounce), reference: spring)
        XCTAssertEqual([measured.changeLabel, measured.changeValue, measured.changeUnit], ["Damping", "0.68", ""])
        XCTAssertTrue(measured.detail.contains("change to \(measured.changeValue) "), "the table and the sentence give one figure")
        let ceiling = LimitText.summary(result(0.75, .bounce, ceiling: true), reference: spring)
        XCTAssertEqual([ceiling.changeLabel, ceiling.changeValue, ceiling.changeUnit], ["Damping", "None", ""])
    }

    func testTheThirdFigureKeepsThePercentageWhereThereIsNothingBetterToSay() {
        let floor = LimitText.summary(result(0.005, .bounce, floor: true), reference: spring)
        XCTAssertEqual([floor.changeLabel, floor.changeValue, floor.changeUnit], ["Threshold", "<0.5", "%"])
        let notASpring = LimitText.summary(result(0.12, .bounce), reference: curve)
        XCTAssertEqual([notASpring.changeLabel, notASpring.changeValue, notASpring.changeUnit], ["Threshold", "12", "%"])
    }

    func testTheTurnNoteSaysWhatEightAndFortyAreFromTheSessionsOwnLimits() {
        XCTAssertEqual(
            LimitText.turnNote,
            "A turn is a switch between right and wrong. The test ends after \(LimitSession.maxReversals) turns, or \(LimitSession.maxTrials) rounds.")
        XCTAssertEqual(LimitText.turnNote, "A turn is a switch between right and wrong. The test ends after 8 turns, or 40 rounds.")
    }

    func testTheTurnNoteInTwoLinesIsTheSameNoteSplitAtTheSentence() {
        XCTAssertEqual(LimitText.turnNoteLines.count, 2)
        XCTAssertEqual(LimitText.turnNoteLines.joined(separator: " "), LimitText.turnNote)
        XCTAssertTrue(LimitText.turnNoteLines.allSatisfy { $0.hasSuffix(".") })
    }
}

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
        XCTAssertEqual(summary.headline, "You can feel 9%")
        XCTAssertEqual(summary.detail, "A 9% change in duration. At 350 ms that is 31 ms.")
        XCTAssertEqual(summary.thresholdCell, "8.9 %")
        XCTAssertEqual(summary.millisecondsCell, "31 ms")
        XCTAssertEqual(summary.thresholdLabel, "8.9%")
    }

    func testSmallThresholdsKeepADecimalSoTheyNeverReadAsZero() {
        XCTAssertEqual(LimitText.percentText(0.007), "0.7%")
        XCTAssertEqual(LimitText.percentText(0.0996), "10%")
        XCTAssertEqual(LimitText.percentText(1.0), "100%")
    }

    func testFloorSaysTheTestRanOutOfRoomNotThatThereIsNoLimit() {
        let summary = LimitText.summary(result(0.005, floor: true), reference: curve)
        XCTAssertEqual(summary.outcome, .floor)
        XCTAssertEqual(summary.headline, "Below 0.5%")
        XCTAssertEqual(summary.detail, "You reached the floor of this test. You were still telling them apart at 0.5%.")
        XCTAssertNil(summary.millisecondsCell)
    }

    func testCeilingFindsNoLimit() {
        let summary = LimitText.summary(result(1.0, ceiling: true), reference: curve)
        XCTAssertEqual(summary.outcome, .ceiling)
        XCTAssertEqual(summary.headline, "No limit found")
        XCTAssertEqual(summary.detail, "This test could not find your limit.")
        XCTAssertNil(summary.millisecondsCell)
    }

    func testBounceHasNoMillisecondsAndNamesTheDampingItCameFrom() {
        let summary = LimitText.summary(result(0.12, .bounce), reference: spring)
        XCTAssertEqual(summary.headline, "You can feel 12%")
        XCTAssertEqual(summary.detail, "A 12% change in bounce. Damping 0.80 against 0.68.")
        XCTAssertNil(summary.millisecondsCell)
    }

    func testBounceOnAReferenceThatIsNotASpringKeepsOnlyTheFirstSentence() {
        XCTAssertEqual(LimitText.summary(result(0.12, .bounce), reference: curve).detail, "A 12% change in bounce.")
    }

    // MARK: Staircase

    func testScaleBracketsTheDeltasAndThresholdWithRoundGridlines() {
        let scale = StaircaseScale(deltas: [0.40, 0.267, 0.12, 0.06], threshold: 0.089)
        XCTAssertEqual(scale.lower, 0.05)
        XCTAssertEqual(scale.upper, 0.5)
        XCTAssertEqual(scale.gridlines, [0.05, 0.1, 0.2, 0.5])
        XCTAssertEqual(scale.position(0.05), 0, accuracy: 1e-12)
        XCTAssertEqual(scale.position(0.5), 1, accuracy: 1e-12)
        XCTAssertEqual(scale.position(sqrt(0.05 * 0.5)), 0.5, accuracy: 1e-12, "log scale: the geometric mean is the middle")
    }

    func testScaleNeverCollapsesWhenEveryDeltaIsTheSame() {
        let scale = StaircaseScale(deltas: [0.005, 0.005, 0.005], threshold: 0.005)
        XCTAssertLessThan(scale.lower, scale.upper)
        XCTAssertEqual(scale.position(0.005), 0, accuracy: 1e-12)
        let top = StaircaseScale(deltas: [1, 1], threshold: 1)
        XCTAssertLessThan(top.lower, top.upper)
        XCTAssertEqual(top.position(1), 1, accuracy: 1e-12)
    }

    func testScaleWithNoDeltasStillHasARange() {
        let scale = StaircaseScale(deltas: [], threshold: 0.09)
        XCTAssertLessThan(scale.lower, scale.upper)
        XCTAssertTrue((0...1).contains(scale.position(0.09)))
    }

    func testLabelledRoundsThinOutAfterTwenty() {
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 8), Array(1...8))
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 20), Array(1...20))
        let forty = StaircaseScale.labelledRounds(count: 40)
        XCTAssertEqual(forty.first, 1)
        XCTAssertEqual(forty.last, 40)
        XCTAssertLessThanOrEqual(forty.count, 21)
        XCTAssertEqual(StaircaseScale.labelledRounds(count: 0), [])
    }

    func testStaircaseDescriptionNamesStartEndTurnsAndThreshold() {
        let full = LimitResult(
            threshold: 0.089, dimension: .duration, trials: 4, reversals: 2, hitCeiling: false, hitFloor: false,
            deltas: [0.4, 0.2, 0.1, 0.2], reversalRounds: [2, 3])
        let text = LimitText.staircaseDescription(full, summary: LimitText.summary(full, reference: curve))
        XCTAssertEqual(
            text,
            "Staircase of 4 rounds. It started at 40% and ended at 20%. It turned around at rounds 3, 4. Threshold 8.9%.")
    }

    func testStaircaseDescriptionAdmitsMissingHistory() {
        let old = result(0.089)
        let text = LimitText.staircaseDescription(old, summary: LimitText.summary(old, reference: curve))
        XCTAssertEqual(text, "Staircase. The steps were not kept for this test. You can feel 9%.")
    }
}

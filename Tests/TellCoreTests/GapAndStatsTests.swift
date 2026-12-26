import XCTest
@testable import TellCore

final class GapAnalysisTests: XCTestCase {
    private let a = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
    private let b = MotionSpec.spring(response: 0.30, dampingRatio: 0.8)

    func testIdenticalSpecsHaveNoGap() {
        let gap = GapAnalysis.gap(a, a)
        XCTAssertEqual(gap.maxDifference, 0)
        XCTAssertEqual(gap.time, 0)
        XCTAssertEqual(gap.window, a.settlingDuration)
    }

    func testResponse035Against030() {
        let gap = GapAnalysis.gap(a, b)
        // The spec guessed 0.094; Apple's Spring measures 0.0968.
        XCTAssertEqual(gap.maxDifference, 0.0968, accuracy: 0.0005)
        XCTAssertEqual(gap.time, 0.100, accuracy: 0.02)
        XCTAssertEqual(gap.window, max(a.settlingDuration, b.settlingDuration))
    }

    func testGapIsSymmetric() {
        XCTAssertEqual(GapAnalysis.gap(a, b), GapAnalysis.gap(b, a))
    }

    func testGapBetweenCurveAndSpringUsesTheLongerWindow() {
        let curve = MotionSpec.linear(duration: 0.2)
        let gap = GapAnalysis.gap(curve, a)
        XCTAssertEqual(gap.window, a.settlingDuration)
        XCTAssertGreaterThan(gap.maxDifference, 0)
    }

    func testExposuresSampleEqualStepsIncludingBothEnds() {
        let linear = MotionSpec.linear(duration: 1)
        let values = GapAnalysis.exposures(linear, count: 5, window: 1)
        XCTAssertEqual(values, [0, 0.25, 0.5, 0.75, 1])
        XCTAssertEqual(GapAnalysis.exposures(a, count: 3, window: 2)[0], 0)
        XCTAssertEqual(GapAnalysis.exposures(a, count: 3, window: 2)[2], a.progress(at: 2))
        XCTAssertEqual(GapAnalysis.exposures(linear, count: 1, window: 1), [0])
        XCTAssertEqual(GapAnalysis.exposures(linear, count: 0, window: 1), [])
    }

    func testBelowDisplayResolution() {
        let tiny = Gap(maxDifference: 0.001, time: 0.1, window: 0.5)
        XCTAssertTrue(GapAnalysis.isBelowDisplayResolution(tiny, travelPoints: 400, scale: 2))      // 0.8 px
        XCTAssertFalse(GapAnalysis.isBelowDisplayResolution(tiny, travelPoints: 600, scale: 2))     // 1.2 px
        XCTAssertFalse(GapAnalysis.isBelowDisplayResolution(tiny, travelPoints: 1000, scale: 1))    // exactly 1 px
        XCTAssertTrue(GapAnalysis.isBelowDisplayResolution(tiny, travelPoints: 600, scale: 1))
    }
}

final class StatsTests: XCTestCase {
    func testBinomialTails() {
        XCTAssertEqual(Stats.binomialTail(correct: 12, of: 12), 1.0 / 4096, accuracy: 1e-15)
        XCTAssertEqual(Stats.binomialTail(correct: 11, of: 12), 13.0 / 4096, accuracy: 1e-15)
        XCTAssertEqual(Stats.binomialTail(correct: 9, of: 12), 299.0 / 4096, accuracy: 1e-15)
        XCTAssertEqual(Stats.binomialTail(correct: 6, of: 12), 2510.0 / 4096, accuracy: 1e-15)
        XCTAssertEqual(Stats.binomialTail(correct: 0, of: 12), 1)
        XCTAssertEqual(Stats.binomialTail(correct: 24, of: 24), 1.0 / 16_777_216, accuracy: 1e-18)
    }

    func testBinomialTailEdges() {
        XCTAssertEqual(Stats.binomialTail(correct: -3, of: 12), 1)
        XCTAssertEqual(Stats.binomialTail(correct: 13, of: 12), 0)
        XCTAssertEqual(Stats.binomialTail(correct: 0, of: 0), 1)
        XCTAssertEqual(Stats.binomialTail(correct: 1, of: 0), 0)
    }

    func testBinomialTailIsContinuousAcrossTheExactAndLogBranches() {
        // n = 60 uses integers, n = 61 uses lgamma; P(X >= 31) for n = 61 is exactly one half.
        XCTAssertEqual(Stats.binomialTail(correct: 31, of: 61), 0.5, accuracy: 1e-12)
        XCTAssertEqual(Stats.binomialTail(correct: 30, of: 60), 0.5 + 0.5 * 0.10260, accuracy: 1e-4)
        // P(X >= 50) for n = 100 is 0.5 + P(X = 50) / 2.
        XCTAssertEqual(Stats.binomialTail(correct: 50, of: 100), 0.5 + 0.5 * 0.0795892373871787, accuracy: 1e-12)
        XCTAssertEqual(Stats.binomialTail(correct: 1000, of: 1000), 0, accuracy: 1e-300)
        XCTAssertEqual(Stats.binomialTail(correct: 1, of: 1000), 1, accuracy: 1e-12)
    }

    func testFormatP() {
        XCTAssertEqual(Stats.formatP(13.0 / 4096), "0.003")
        XCTAssertEqual(Stats.formatP(299.0 / 4096), "0.073")
        XCTAssertEqual(Stats.formatP(1.0 / 4096), "< 0.001")
        XCTAssertEqual(Stats.formatP(0), "< 0.001")
        XCTAssertEqual(Stats.formatP(0.000999), "< 0.001")
        XCTAssertEqual(Stats.formatP(0.001), "0.001")
        XCTAssertEqual(Stats.formatP(1), "1.000")
        XCTAssertEqual(Stats.formatP(0.9996), "1.000")
        XCTAssertEqual(Stats.formatP(.nan), "1.000")
    }

    func testVerdictThresholds() {
        XCTAssertEqual(Verdict(pValue: 0), .canTell)
        XCTAssertEqual(Verdict(pValue: 0.05), .canTell)
        XCTAssertEqual(Verdict(pValue: 0.05.nextUp), .tooClose)
        XCTAssertEqual(Verdict(pValue: 0.20), .tooClose)
        XCTAssertEqual(Verdict(pValue: 0.20.nextUp), .guessing)
        XCTAssertEqual(Verdict(pValue: 1), .guessing)
    }

    func testVerdictForRealScores() {
        let expected: [Int: Verdict] = [12: .canTell, 10: .canTell, 9: .tooClose, 8: .tooClose, 7: .guessing, 6: .guessing]
        for (correct, verdict) in expected {
            XCTAssertEqual(Verdict(pValue: Stats.binomialTail(correct: correct, of: 12)), verdict, "\(correct) of 12")
        }
    }
}

import XCTest
@testable import TellCore

final class ChartScaleTests: XCTestCase {
    private let quick = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.15)
    private let slow = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 1.075)

    func testTimeAxisCoversTheSlowerMotion() {
        let scale = ChartScale(a: quick, b: slow)
        XCTAssertGreaterThanOrEqual(scale.tMax, 1.075)
        XCTAssertLessThan(scale.tMax, 1.4)
        XCTAssertEqual(scale.ticks.last ?? 0, scale.tMax, accuracy: 1e-9)
        XCTAssertLessThanOrEqual(scale.ticks.count, 8)
        XCTAssertEqual(scale.ticks.first, 0)
    }

    func testTimeAxisFollowsAWhenThereIsNoB() {
        let alone = ChartScale(a: quick, b: nil)
        XCTAssertGreaterThanOrEqual(alone.tMax, 0.15)
        XCTAssertLessThan(alone.tMax, 0.3)
    }

    func testAChartWithNoSpecStillHasAxes() {
        let empty = ChartScale(a: nil, b: nil)
        XCTAssertGreaterThan(empty.tMax, 0.2)
        XCTAssertEqual(empty.ticks.first, 0)
        XCTAssertEqual(empty.ticks.last ?? 0, empty.tMax, accuracy: 1e-9)
        XCTAssertEqual(empty.pMin, 0)
        XCTAssertEqual(empty.pMax, 1.14, accuracy: 1e-12)
    }

    func testAChartWithOnlyBFollowsB() {
        XCTAssertEqual(ChartScale(a: nil, b: quick), ChartScale(a: quick, b: nil))
    }

    func testTicksAreRoundAndFewForEveryLength() {
        for seconds in [0.01, 0.04, 0.1, 0.27, 0.6, 0.9, 1.4, 2.9, 4.4, 7.3, 10.0] {
            let scale = ChartScale(a: .linear(duration: seconds), b: nil)
            XCTAssertGreaterThanOrEqual(scale.tMax, seconds, "\(seconds)")
            XCTAssertLessThanOrEqual(scale.ticks.count, 8, "\(seconds)")
            XCTAssertGreaterThanOrEqual(scale.ticks.count, 2, "\(seconds)")
            XCTAssertEqual(scale.ticks.last ?? 0, scale.tMax, accuracy: 1e-9, "\(seconds)")
        }
    }

    func testLabelsAreMillisecondsThenSecondsAndOnlyTheLastHasAUnit() {
        let short = ChartScale(a: .linear(duration: 0.5), b: nil)
        let labels = short.ticks.indices.map(short.label(forTick:))
        XCTAssertEqual(labels.first, "0")
        XCTAssertEqual(labels.last, "\(Int((short.tMax * 1000).rounded())) ms")
        XCTAssertEqual(labels.dropLast().filter { $0.contains("ms") }, [])
        let long = ChartScale(a: .linear(duration: 6), b: nil)
        XCTAssertEqual(long.label(forTick: 0), "0")
        XCTAssertTrue(long.label(forTick: long.ticks.count - 1).hasSuffix(" s"))
    }

    func testProgressAxisKeepsItsOldRangeWhenNothingOvershoots() {
        let scale = ChartScale(a: quick, b: slow)
        XCTAssertEqual(scale.pMin, 0)
        XCTAssertEqual(scale.pMax, 1.14, accuracy: 1e-12)
    }

    func testProgressAxisGrowsForAnOvershootingSpring() {
        let bouncy = MotionSpec.spring(response: 0.6, dampingRatio: 0.1)
        let scale = ChartScale(a: quick, b: bouncy)
        XCTAssertGreaterThan(bouncy.peakOvershoot, 0.5)
        XCTAssertGreaterThan(scale.pMax, 1 + bouncy.peakOvershoot)
        XCTAssertGreaterThanOrEqual(scale.tMax, bouncy.settlingDuration)
    }

    func testProgressAxisGrowsBelowZeroForAnUndershootingCurve() {
        let dip = MotionSpec.bezier(x1: 0.3, y1: -0.8, x2: 0.6, y2: 1, duration: 0.4)
        let scale = ChartScale(a: dip, b: nil)
        XCTAssertLessThan(scale.pMin, -0.1)
    }

    func testEveryDrawnPointStaysInsideTheAxes() {
        let specs: [MotionSpec] = [
            .spring(response: 0.6, dampingRatio: 0.05), .spring(response: 0.4, dampingRatio: 0.5), .spring(response: 2, dampingRatio: 1),
            .bezier(x1: 0.3, y1: -0.8, x2: 0.6, y2: 1.7, duration: 0.4), quick, slow,
        ]
        for a in specs {
            for b in specs {
                let scale = ChartScale(a: a, b: b)
                for spec in [a, b] {
                    for k in 0...ChartScale.samples {
                        let value = spec.progress(at: scale.tMax * Double(k) / Double(ChartScale.samples))
                        XCTAssertLessThanOrEqual(value, scale.pMax)
                        XCTAssertGreaterThanOrEqual(value, scale.pMin)
                    }
                }
            }
        }
    }
}

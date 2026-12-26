import XCTest
@testable import TellCore

final class PlateGeometryTests: XCTestCase {
    private let a = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
    private let b = MotionSpec.spring(response: 0.30, dampingRatio: 0.8)

    func testOffsetsAreGapAnalysisExposuresTimesTravel() {
        let plate = PlateGeometry(a: a, b: b, exposureCount: 14, travel: 640)
        let window = GapAnalysis.gap(a, b).window
        XCTAssertEqual(plate.window, window)
        XCTAssertEqual(plate.a.offsets, GapAnalysis.exposures(a, count: 14, window: window).map { $0 * 640 })
        XCTAssertEqual(plate.b.offsets, GapAnalysis.exposures(b, count: 14, window: window).map { $0 * 640 })
        XCTAssertEqual(plate.a.offsets.count, 14)
    }

    func testTimesAreThirteenEqualIntervalsAcrossTheWindow() {
        let plate = PlateGeometry(a: a, b: b, travel: 100)
        XCTAssertEqual(plate.a.times.count, 14)
        XCTAssertEqual(plate.a.times.first, 0)
        XCTAssertEqual(try XCTUnwrap(plate.a.times.last), plate.window, accuracy: 1e-12)
        XCTAssertEqual(plate.a.times[1], plate.window / 13, accuracy: 1e-12)
        XCTAssertEqual(plate.a.times, plate.b.times)
        XCTAssertEqual(plate.a.offsets.first, 0)
    }

    func testExposureIntervalIsTheStepBetweenExposures() {
        let plate = PlateGeometry(a: a, b: b, travel: 100)
        XCTAssertEqual(plate.exposureInterval, plate.a.times[1] - plate.a.times[0], accuracy: 1e-12)
        XCTAssertEqual(PlateGeometry(a: a, b: b, exposureCount: 1, travel: 100).exposureInterval, 0)
    }

    func testGapMarkSnapsToTheNearestExposureTime() throws {
        let plate = PlateGeometry(a: a, b: b, exposureCount: 14, travel: 640)
        let mark = try XCTUnwrap(plate.gapMark)
        let nearest = plate.a.times.indices.min { abs(plate.a.times[$0] - plate.gap.time) < abs(plate.a.times[$1] - plate.gap.time) }
        XCTAssertEqual(mark.index, nearest)
        XCTAssertEqual(mark.time, plate.a.times[mark.index])
        XCTAssertEqual(mark.aOffset, plate.a.offsets[mark.index])
        XCTAssertEqual(mark.bOffset, plate.b.offsets[mark.index])
        XCTAssertEqual(mark.distance, abs(mark.aOffset - mark.bOffset), accuracy: 1e-12)
        XCTAssertEqual(plate.gap, GapAnalysis.gap(a, b))
        // A snapped exposure can only show less than the true peak, and not by much at 14 exposures.
        XCTAssertLessThanOrEqual(mark.distance, plate.gap.maxDifference * 640 + 1e-9)
        XCTAssertGreaterThan(mark.distance, plate.gap.maxDifference * 640 * 0.6)
    }

    func testIdenticalSpecsHaveNoDistanceAtTheMark() throws {
        let plate = PlateGeometry(a: a, b: a, travel: 640)
        XCTAssertEqual(try XCTUnwrap(plate.gapMark).distance, 0)
        XCTAssertEqual(plate.gapMark?.index, 0)
    }

    func testDegenerateCounts() {
        XCTAssertNil(PlateGeometry(a: a, b: b, exposureCount: 0, travel: 1).gapMark)
        XCTAssertTrue(PlateGeometry(a: a, b: b, exposureCount: -3, travel: 1).a.offsets.isEmpty)
        let one = PlateGeometry(a: a, b: b, exposureCount: 1, travel: 10)
        XCTAssertEqual(one.a.offsets, [0])
        XCTAssertEqual(one.gapMark?.index, 0)
    }
}

final class LimitAnswerTests: XCTestCase {
    /// Which interval truly holds more of the asked quality, read from the specs alone.
    private func firstIsMore(_ session: LimitSession) -> Bool? {
        guard let trial = session.current else { return nil }
        let (first, second) = session.specs(for: trial)
        switch (session.dimension, first, second) {
        case (.duration, _, _): return first.settlingDuration < second.settlingDuration
        case let (.bounce, .spring(_, z1), .spring(_, z2)): return z1 < z2
        default: return nil
        }
    }

    private func check(_ dimension: LimitDimension, truthful: Bool) throws {
        var rng = SeededGenerator(seed: 7)
        var session = try LimitSession(
            reference: .spring(response: 0.35, dampingRatio: 0.8), dimension: dimension, using: &rng)
        var answered = 0
        while let truth = firstIsMore(session), answered < 12 {
            let picked = truthful ? truth : !truth
            session.answer(firstWasMore: LimitAnswer.firstWasMore(pickedFirst: picked, dimension: dimension), using: &rng)
            XCTAssertEqual(session.trials[answered].isCorrect, truthful, "\(dimension) trial \(answered)")
            answered += 1
        }
        XCTAssertGreaterThan(answered, 0)
    }

    func testAnAccuratePickIsRecordedAsCorrectInBothDimensions() throws {
        try check(.duration, truthful: true)
        try check(.bounce, truthful: true)
    }

    func testAWrongPickIsRecordedAsWrongInBothDimensions() throws {
        try check(.duration, truthful: false)
        try check(.bounce, truthful: false)
    }
}

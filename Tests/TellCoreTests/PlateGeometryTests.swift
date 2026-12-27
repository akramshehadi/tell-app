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

    func testGapMarkIsAtTheTrueGapMomentNotTheNearestExposure() throws {
        // Row 96: this pair put the bracket at 192 ms and 172 pt while the label said 234 ms and 199 pt.
        let bouncyA = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
        let bouncyB = MotionSpec.spring(response: 0.45, dampingRatio: 0.4)
        for count in [6, 14, 40] {
            for travel in [120.0, 460.0, 800.0, 1300.0] {
                let plate = PlateGeometry(a: bouncyA, b: bouncyB, exposureCount: count, travel: travel)
                let mark = try XCTUnwrap(plate.gapMark)
                XCTAssertEqual(mark.time, plate.gap.time, accuracy: 1e-12)
                XCTAssertEqual(mark.aOffset, bouncyA.progress(at: plate.gap.time) * travel, accuracy: 1e-9)
                XCTAssertEqual(mark.bOffset, bouncyB.progress(at: plate.gap.time) * travel, accuracy: 1e-9)
                XCTAssertEqual(mark.distance, plate.gap.maxDifference * travel, accuracy: 0.5, "count \(count), travel \(travel)")
            }
        }
        let plate = PlateGeometry(a: bouncyA, b: bouncyB, exposureCount: 14, travel: 800)
        XCTAssertEqual(try XCTUnwrap(plate.gapMark).distance, 199, accuracy: 0.5)
    }

    func testGapMarkAgreesWithTheLabelledDistanceForOrdinaryPairsToo() throws {
        let plate = PlateGeometry(a: a, b: b, exposureCount: 14, travel: 640)
        let mark = try XCTUnwrap(plate.gapMark)
        XCTAssertEqual(plate.gap, GapAnalysis.gap(a, b))
        XCTAssertEqual(mark.distance, plate.gap.maxDifference * 640, accuracy: 0.5)
        XCTAssertEqual(mark.distance, abs(mark.aOffset - mark.bOffset), accuracy: 1e-12)
    }

    func testDrawnLeavesOutExposuresNextToTheDashedMark() {
        let plate = PlateGeometry(a: .linear(duration: 0.3), b: .linear(duration: 0.4), exposureCount: 14, travel: 1300)
        let plain = plate.b.drawn
        let target = plate.b.offsets[5] + 1
        let without = plate.b.drawn(avoiding: target)
        XCTAssertFalse(without.contains(5))
        XCTAssertEqual(without, plain.filter { $0 != 5 && abs(plate.b.offsets[$0] - target) >= PlateGeometry.minimumSeparation })
        XCTAssertEqual(plate.b.drawn(avoiding: nil), plain)
        XCTAssertEqual(plate.b.drawn(avoiding: -500), plain)
    }

    func testIdenticalSpecsHaveNoDistanceAtTheMark() throws {
        let plate = PlateGeometry(a: a, b: a, travel: 640)
        XCTAssertEqual(try XCTUnwrap(plate.gapMark).distance, 0)
        XCTAssertEqual(plate.gapMark?.time, 0)
    }

    func testDegenerateCounts() {
        XCTAssertNil(PlateGeometry(a: a, b: b, exposureCount: 0, travel: 1).gapMark)
        XCTAssertTrue(PlateGeometry(a: a, b: b, exposureCount: -3, travel: 1).a.offsets.isEmpty)
        let one = PlateGeometry(a: a, b: b, exposureCount: 1, travel: 10)
        XCTAssertEqual(one.a.offsets, [0])
        XCTAssertNotNil(one.gapMark)
    }

    func testDrawnExposuresSkipOnesWithin2PtOfTheLastDrawn() {
        let plate = PlateGeometry(a: a, b: b, exposureCount: 14, travel: 640)
        for track in [plate.a, plate.b] {
            let drawn = track.drawn
            XCTAssertEqual(drawn.first, 0)
            XCTAssertEqual(drawn.last, 13, "the resting exposure is always drawn")
            XCTAssertEqual(drawn, drawn.sorted())
            for (previous, next) in zip(drawn, drawn.dropFirst()).dropLast() {
                XCTAssertGreaterThanOrEqual(abs(track.offsets[next] - track.offsets[previous]), PlateGeometry.minimumSeparation)
            }
        }
        // Near the end the spring has settled, so exposures there pile up; they must not all be drawn.
        XCTAssertLessThan(plate.a.drawn.count, 14)
    }

    func testDrawnKeepsEveryExposureWhenTheyAreSpreadOut() {
        let wide = PlateGeometry(a: .linear(duration: 0.3), b: .linear(duration: 0.4), exposureCount: 14, travel: 1300)
        XCTAssertEqual(wide.b.drawn, Array(0..<14))
        // A is done at 0.3 s, so the exposures after the first at rest repeat it; only the final one is kept.
        XCTAssertEqual(wide.a.drawn, Array(0...10) + [13])
    }

    func testDrawnAlwaysEndsOnTheFinalExposureEvenWhenItBarelyMoved() {
        let tiny = PlateGeometry(a: a, b: b, exposureCount: 14, travel: 1)
        XCTAssertEqual(tiny.a.drawn, [0, 13])
        XCTAssertEqual(PlateGeometry(a: a, b: b, exposureCount: 1, travel: 10).a.drawn, [0])
        XCTAssertEqual(PlateGeometry(a: a, b: b, exposureCount: 0, travel: 10).a.drawn, [])
    }

    func testReachIsOneForMotionsThatNeverOvershoot() {
        let smooth = MotionSpec.bezier(x1: 0.42, y1: 0, x2: 0.58, y2: 1, duration: 0.3)
        XCTAssertEqual(PlateGeometry.reach(a: smooth, b: .linear(duration: 0.4)), 1)
        XCTAssertEqual(PlateGeometry.fittedTravel(room: 600, a: smooth, b: .linear(duration: 0.4)), 600)
    }

    func testFittedTravelKeepsTheLargestOvershootInsideTheRoom() {
        let bouncy = MotionSpec.spring(response: 0.6, dampingRatio: 0.3)
        let room = 600.0
        let travel = PlateGeometry.fittedTravel(room: room, a: a, b: bouncy)
        XCTAssertLessThan(travel, room)
        let plate = PlateGeometry(a: a, b: bouncy, exposureCount: 14, travel: travel)
        let farthest = max(plate.a.offsets.max() ?? 0, plate.b.offsets.max() ?? 0)
        XCTAssertLessThanOrEqual(farthest, room + 1e-9)
        XCTAssertEqual(bouncy.peakOvershoot + 1, PlateGeometry.reach(a: a, b: bouncy), accuracy: 1e-12)
        // The unscaled plate does run past the room, which is the bug this fixes.
        let raw = PlateGeometry(a: a, b: bouncy, exposureCount: 14, travel: room)
        XCTAssertGreaterThan(raw.b.offsets.max() ?? 0, room)
    }

    func testEitherMotionSetsTheReach() {
        let bouncy = MotionSpec.spring(response: 0.5, dampingRatio: 0.4)
        XCTAssertEqual(PlateGeometry.reach(a: bouncy, b: a), PlateGeometry.reach(a: a, b: bouncy))
        XCTAssertGreaterThan(PlateGeometry.reach(a: bouncy, b: a), 1.2)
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

final class PlateNoteTests: XCTestCase {
    /// The bouncy pair of the reveal at 1200 pt: A is nearly home at the gap moment while B has overshot, so the
    /// bracket starts just right of the End rule and the note's natural left-hand spot ran across it.
    private func bouncyBracket() throws -> (left: Double, right: Double, start: Double, end: Double) {
        let a = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
        let b = MotionSpec.spring(response: 0.45, dampingRatio: 0.4)
        let start = 200.0, grid = 1152.0
        let travel = (grid - 40 - start) / PlateGeometry.reach(a: a, b: b)
        let mark = try XCTUnwrap(PlateGeometry(a: a, b: b, exposureCount: 14, travel: travel).gapMark)
        let xs = [start + mark.aOffset, start + mark.bOffset]
        return (xs.min()! + 20, xs.max()! + 20, start, start + travel)
    }

    func testTheBouncyNoteDoesNotRunAcrossTheEndRule() throws {
        let bracket = try bouncyBracket()
        let width = 252.0
        let natural = bracket.left - PlateNote.bracketGap - width
        XCTAssertGreaterThan(natural + width, bracket.end - PlateNote.clearance, "the bug: the left-hand note reaches the End rule")
        let x = try XCTUnwrap(PlateNote.place(
            side: .left, width: width, bracketLeft: bracket.left, bracketRight: bracket.right,
            rules: [bracket.start, bracket.end], bounds: bracket.start...1152))
        XCTAssertLessThanOrEqual(x + width, bracket.end - PlateNote.clearance)
        XCTAssertGreaterThanOrEqual(x, bracket.start + PlateNote.clearance)
    }

    func testRightSideSlidesPastARuleItWouldTouch() {
        let x = PlateNote.place(
            side: .right, width: 100, bracketLeft: 300, bracketRight: 400, rules: [200, 500], bounds: 200...900)
        XCTAssertEqual(x, 506)
    }

    func testANoteThatFitsStaysWhereItIs() {
        let x = PlateNote.place(
            side: .right, width: 100, bracketLeft: 300, bracketRight: 400, rules: [200, 900], bounds: 200...1100)
        XCTAssertEqual(x, 416)
        XCTAssertEqual(
            PlateNote.place(side: .left, width: 100, bracketLeft: 600, bracketRight: 700, rules: [200, 900], bounds: 200...1100), 484)
    }

    func testNoSpotWhenSlidingRunsIntoTheOtherRuleOrTheBounds() {
        XCTAssertNil(PlateNote.place(
            side: .left, width: 300, bracketLeft: 520, bracketRight: 700, rules: [200, 500], bounds: 200...900))
        XCTAssertNil(PlateNote.place(
            side: .right, width: 300, bracketLeft: 300, bracketRight: 400, rules: [200, 500], bounds: 200...700))
    }
}

import XCTest
@testable import TellCore

final class GapLabelPlacementTests: XCTestCase {
    private typealias Box = GapLabelPlacement.Box
    private let plot = Box(x: 0, y: 0, width: 1000, height: 300)
    private let label = (width: 200.0, height: 14.0)

    private func place(
        dropX: Double = 500, top: Double = 100, bottom: Double = 160, levels: [Double] = [20, 280],
        avoiding: [Box] = [], curves: [[(x: Double, y: Double)]] = []
    ) -> Box? {
        GapLabelPlacement.place(
            size: label, plot: plot, dropX: dropX, gapTop: top, gapBottom: bottom, levels: levels, avoiding: avoiding, curves: curves)
    }

    func testFreeGroundTakesTheFirstCandidateRightOfTheDropLineCentredOnTheGap() {
        let box = place()
        XCTAssertEqual(box, Box(x: 508, y: 123, width: 200, height: 14))
    }

    func testACurveThroughTheFirstSpotMovesItLeft() {
        let curve = [(x: 600.0, y: 110.0), (x: 600.0, y: 170.0)]
        XCTAssertEqual(place(curves: [curve]), Box(x: 292, y: 123, width: 200, height: 14))
    }

    func testBothSidesBlockedGoesRightAndAbove() {
        let curves = [[(x: 600.0, y: 110.0), (x: 600.0, y: 170.0)], [(x: 400.0, y: 110.0), (x: 400.0, y: 170.0)]]
        XCTAssertEqual(place(curves: curves)?.y, 100 - 8 - 14)
        XCTAssertEqual(place(curves: curves)?.x, 508)
    }

    func testAboveAndBelowAreOnlyTriedAfterThePlainSides() {
        let wall = [[(x: 0.0, y: 135.0), (x: 1000.0, y: 135.0)]]
        let box = place(curves: wall)
        XCTAssertEqual(box?.x, 508)
        XCTAssertEqual(box?.y, 78, "right and above, the third candidate")
        let ceiling = [[(x: 0.0, y: 135.0), (x: 1000.0, y: 135.0)], [(x: 0.0, y: 80.0), (x: 1000.0, y: 80.0)]]
        XCTAssertEqual(place(curves: ceiling)?.y, 168, "right and below")
    }

    func testLeftCandidatesComeAfterAllTheRightOnes() {
        let right = [(x: 700.0, y: 110.0), (x: 700.0, y: 170.0)]
        let above = [(x: 0.0, y: 78.0), (x: 1000.0, y: 78.0)]
        let below = [(x: 0.0, y: 175.0), (x: 1000.0, y: 175.0)]
        // A wall on the right and a line above and below leave the left, centred spot as the only free one.
        XCTAssertEqual(place(curves: [right, above, below])?.x, 292)
        XCTAssertEqual(place(curves: [right, above, below])?.y, 123)
    }

    func testALevelLineWithinFourPointsRejectsACandidate() {
        // Centred candidate spans y 123...137: a line at 141 is 4 pt away and is allowed, one at 140 is not.
        XCTAssertEqual(place(levels: [141])?.y, 123)
        XCTAssertNotEqual(place(levels: [140])?.y, 123)
        XCTAssertNotEqual(place(levels: [119.5])?.y, 123)
        XCTAssertEqual(place(levels: [119])?.y, 123)
    }

    func testAnAxisLabelWithinFourPointsRejectsACandidate() {
        let near = Box(x: 711, y: 120, width: 20, height: 10)
        XCTAssertNotEqual(place(avoiding: [near])?.x, 508, "3 pt from the label")
        let far = Box(x: 712, y: 120, width: 20, height: 10)
        XCTAssertEqual(place(avoiding: [far])?.x, 508)
    }

    func testTheLabelMustStayInsideThePlot() {
        XCTAssertEqual(place(dropX: 900)?.x, 692, "no room on the right, so the left")
        XCTAssertNil(GapLabelPlacement.place(
            size: (width: 1200, height: 14), plot: plot, dropX: 500, gapTop: 100, gapBottom: 160, levels: [], avoiding: [], curves: []))
    }

    func testNilWhenNothingQualifies() {
        let columns = (0..<10).map { (x: Double($0) * 100 + 50, y: 0.0) }
        let blocking = columns.map { [(x: $0.x, y: 0.0), (x: $0.x, y: 300.0)] }
        XCTAssertNil(place(curves: blocking))
        XCTAssertNil(place(avoiding: [Box(x: 0, y: 0, width: 1000, height: 300)]))
    }
}

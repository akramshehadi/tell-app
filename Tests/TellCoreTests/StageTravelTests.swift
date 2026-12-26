import XCTest
@testable import TellCore

final class StageTravelTests: XCTestCase {
    func testWithoutOvershootTheTravelIsTheOldOne() {
        for width in [600.0, 780, 1000, 1600] {
            let layout = StageTravel.slide(width: width, objectSize: 96)
            XCTAssertEqual(layout.travel, max(0, min(width - 304, 800)), "\(width)")
            XCTAssertEqual(layout.start, (width - layout.travel) / 2, accuracy: 1e-9)
        }
    }

    func testPeakStaysOnTheStageWhateverTheOvershoot() {
        for width in [500.0, 780, 1000, 1600] {
            for reach in [1.0, 1.05, 1.3, 1.85, 1.97] {
                let layout = StageTravel.slide(width: width, objectSize: 96, reach: reach)
                let peakEdge = layout.start + layout.travel * reach + 48
                XCTAssertLessThanOrEqual(peakEdge, width - StageTravel.breathing + 1e-9, "\(width) \(reach)")
                XCTAssertGreaterThan(layout.travel, 0)
            }
        }
    }

    func testBigOvershootShrinksTheTravelAndSmallOvershootDoesNot() {
        let none = StageTravel.slide(width: 780, objectSize: 96)
        XCTAssertLessThan(StageTravel.slide(width: 780, objectSize: 96, reach: 1.85).travel, none.travel)
        let wide = StageTravel.slide(width: 1600, objectSize: 96, reach: 1.1)
        XCTAssertEqual(wide.travel, 800)
    }

    func testTheStartDoesNotMoveWithTheOvershoot() {
        XCTAssertEqual(
            StageTravel.slide(width: 780, objectSize: 96, reach: 1.9).start, StageTravel.slide(width: 780, objectSize: 96).start)
    }
}

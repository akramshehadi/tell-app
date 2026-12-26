import XCTest
@testable import TellCore

final class FrameLogTests: XCTestCase {
    func testEmptyLogIsClean() {
        let log = FrameLog(expectedInterval: 1.0 / 60)
        XCTAssertEqual(log.frameCount, 0)
        XCTAssertEqual(log.lateFrames, 0)
        XCTAssertEqual(log.worstGap, 0)
        XCTAssertTrue(log.isClean)
    }

    func testSteadyFramesAreClean() {
        var log = FrameLog(expectedInterval: 1.0 / 120)
        for k in 0..<120 { log.record(timestamp: 5 + Double(k) / 120) }
        XCTAssertEqual(log.frameCount, 120)
        XCTAssertEqual(log.lateFrames, 0)
        XCTAssertEqual(log.worstGap, 1.0 / 120, accuracy: 1e-9)
        XCTAssertTrue(log.isClean)
    }

    func testLateFramesAreGapsOverOnePointFiveIntervals() {
        var log = FrameLog(expectedInterval: 0.5)
        for timestamp in [0.0, 0.5, 1.25, 1.75, 2.5001, 3.0] { log.record(timestamp: timestamp) }
        // Gaps: 0.5, 0.75 (exactly 1.5x, not late), 0.5, 0.7501 (late), 0.4999.
        XCTAssertEqual(log.frameCount, 6)
        XCTAssertEqual(log.lateFrames, 1)
        XCTAssertEqual(log.worstGap, 0.7501, accuracy: 1e-12)
        XCTAssertFalse(log.isClean)
    }

    func testEveryLateGapCounts() {
        var log = FrameLog(expectedInterval: 0.01)
        for timestamp in [0, 0.05, 0.10, 0.11] { log.record(timestamp: timestamp) }
        XCTAssertEqual(log.lateFrames, 2)
        XCTAssertEqual(log.worstGap, 0.05, accuracy: 1e-12)
    }

    func testNonFiniteTimestampsAreIgnored() {
        var log = FrameLog(expectedInterval: 0.01)
        log.record(timestamp: 0)
        log.record(timestamp: .nan)
        log.record(timestamp: .infinity)
        log.record(timestamp: 0.01)
        XCTAssertEqual(log.frameCount, 2)
        XCTAssertTrue(log.isClean)
    }
}

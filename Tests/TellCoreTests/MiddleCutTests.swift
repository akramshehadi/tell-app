import XCTest
@testable import TellCore

final class MiddleCutTests: XCTestCase {
    private func fitting(_ width: Int) -> (String) -> Bool { { $0.count <= width } }

    func testATextThatFitsIsLeftWhole() {
        XCTAssertEqual(MiddleCut.apply("abcdef", fits: fitting(6)), "abcdef")
    }

    func testTheStartAndTheEndBothShow() {
        XCTAssertEqual(MiddleCut.apply("abcdefghij", fits: fitting(7)), "abc\u{2026}hij")
    }

    func testTheDefaultMayCutASingleCharacter() {
        XCTAssertEqual(MiddleCut.apply("abcdefgh", fits: fitting(8 - 1)), "abc\u{2026}fgh")
    }

    func testACutRemovesAtLeastTheLeastCut() {
        let cut = MiddleCut.apply("abcdefghijkl", leastCut: 4, fits: fitting(11))
        XCTAssertEqual(cut, "abcd\u{2026}ijkl")
        XCTAssertGreaterThanOrEqual("abcdefghijkl".count - (cut.count - 1), 4)
    }

    func testALongerCutIsNotHeldBackByTheLeastCut() {
        XCTAssertEqual(MiddleCut.apply("abcdefghijkl", leastCut: 4, fits: fitting(5)), "ab\u{2026}kl")
    }

    func testNothingFitsIsAnEllipsis() {
        XCTAssertEqual(MiddleCut.apply("abcdef", leastCut: 4, fits: { _ in false }), "\u{2026}")
    }
}

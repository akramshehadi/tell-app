import XCTest
@testable import TellCore

final class SpecPairSizeTests: XCTestCase {
    func testThePairTakesTheSmallerFittedSize() {
        XCTAssertEqual(SpecPairSize.shared([12, 14], floor: 10.5), 12)
        XCTAssertEqual(SpecPairSize.shared([14, 11], floor: 10.5), 11)
    }

    func testEqualSizesStayAsTheyAre() {
        XCTAssertEqual(SpecPairSize.shared([14, 14], floor: 10.5), 14)
    }

    func testNothingGoesUnderTheFloor() {
        XCTAssertEqual(SpecPairSize.shared([9, 14], floor: 10.5), 10.5)
    }

    func testOneLineSharesWithNoOne() {
        XCTAssertEqual(SpecPairSize.shared([13], floor: 10.5), 13)
    }

    func testNoLinesIsTheFloor() {
        XCTAssertEqual(SpecPairSize.shared([], floor: 10), 10)
    }
}

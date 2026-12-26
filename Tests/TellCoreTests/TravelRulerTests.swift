import XCTest
@testable import TellCore

final class TravelRulerTests: XCTestCase {
    func testTicksEveryTenWithMajorsEveryHundred() {
        let ruler = TravelRuler(travel: 800)
        XCTAssertEqual(ruler.ticks.count, 81)
        XCTAssertEqual(ruler.ticks.filter(\.isMajor).map(\.offset), (0...8).map { Double($0) * 100 })
        XCTAssertEqual(ruler.ticks[3], .init(offset: 30, isMajor: false))
    }

    func testLabelsAreRoundAndTheLastTickAlwaysNamesTheEndValue() {
        XCTAssertEqual(TravelRuler(travel: 800).labels.map(\.text), ["0", "100", "200", "300", "400", "500", "600", "700", "800 pt"])
        XCTAssertEqual(TravelRuler(travel: 744).labels.map(\.text), ["0", "100", "200", "300", "400", "500", "600", "744 pt"], "700 is too near the end to keep")
        XCTAssertEqual(TravelRuler(travel: 650).labels.map(\.text), ["0", "100", "200", "300", "400", "500", "600", "650 pt"])
        XCTAssertEqual(TravelRuler(travel: 750).labels.last, .init(offset: 750, text: "750 pt"))
    }

    func testShortTravelStillHasItsZero() {
        XCTAssertEqual(TravelRuler(travel: 60).labels.map(\.text), ["0", "60 pt"])
        XCTAssertEqual(TravelRuler(travel: 40).labels.map(\.text), ["0"])
        XCTAssertEqual(TravelRuler(travel: 0).ticks.count, 1)
    }

    func testNonFiniteTravelIsTreatedAsNothing() {
        XCTAssertEqual(TravelRuler(travel: .nan).travel, 0)
        XCTAssertEqual(TravelRuler(travel: -5).ticks.count, 1)
    }
}

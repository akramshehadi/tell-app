import XCTest
@testable import TellCore

final class TravelRulerTests: XCTestCase {
    func testTicksEveryTenWithMajorsEveryHundred() {
        let ruler = TravelRuler(travel: 800)
        XCTAssertEqual(ruler.ticks.count, 81)
        XCTAssertEqual(ruler.ticks.filter(\.isMajor).map(\.offset), (0...8).map { Double($0) * 100 })
        XCTAssertEqual(ruler.ticks[3], .init(offset: 30, isMajor: false))
    }

    func testLabelsAreRoundAndTheEndCarriesTheUnitOnlyOnAWholeHundred() {
        XCTAssertEqual(TravelRuler(travel: 800).labels.map(\.text), ["0", "100", "200", "300", "400", "500", "600", "700", "800 pt"])
        XCTAssertEqual(TravelRuler(travel: 744).labels.map(\.text), ["0", "100", "200", "300", "400", "500", "600", "700"])
    }

    func testShortTravelStillHasItsZero() {
        XCTAssertEqual(TravelRuler(travel: 60).labels.map(\.text), ["0"])
        XCTAssertEqual(TravelRuler(travel: 0).ticks.count, 1)
    }

    func testNonFiniteTravelIsTreatedAsNothing() {
        XCTAssertEqual(TravelRuler(travel: .nan).travel, 0)
        XCTAssertEqual(TravelRuler(travel: -5).ticks.count, 1)
    }
}

import XCTest
@testable import TellCore

final class HarderTests: XCTestCase {
    private func parsed(_ text: String) throws -> ParsedSpec {
        switch SpecParser.parse(text) {
        case let .success(spec): return spec
        case let .failure(error): throw error
        }
    }

    private func halfway(_ a: String, _ b: String) throws -> String? {
        Harder.halfway(a: try parsed(a), b: try parsed(b))
    }

    func testSpringsAverageResponseAndRatioAndParseBack() throws {
        let text = try XCTUnwrap(try halfway(
            ".spring(response: 0.35, dampingFraction: 0.8)", ".spring(response: 0.30, dampingFraction: 0.6)"))
        XCTAssertEqual(text, ".spring(response: 0.325, dampingFraction: 0.7)")
        assertSpring(try parsed(text).spec, response: 0.325, ratio: 0.7)
    }

    func testBeziersAverageEveryControlPointAndTheDuration() throws {
        let text = try XCTUnwrap(try halfway(
            "cubic-bezier(0.4, 0, 0.2, 1) 300ms", "cubic-bezier(0.2, 0.2, 0.6, 0.8) 400ms"))
        XCTAssertEqual(text, "cubic-bezier(0.3, 0.1, 0.4, 0.9) 350ms")
        assertBezier(try parsed(text).spec, [0.3, 0.1, 0.4, 0.9], duration: 0.35)
    }

    func testOutputFollowsBsDialect() throws {
        let css = try XCTUnwrap(try halfway("cubic-bezier(0.4, 0, 0.2, 1) 300ms", "ease-out 400ms"))
        XCTAssertTrue(css.hasPrefix("cubic-bezier("), css)
        let swiftUI = try XCTUnwrap(try halfway("ease-out 300ms", ".easeInOut(duration: 0.4)"))
        XCTAssertTrue(swiftUI.hasPrefix(".timingCurve("), swiftUI)
        assertBezier(try parsed(swiftUI).spec, [0.21, 0, 0.58, 1], duration: 0.35)
    }

    func testLinearsAverageTheDuration() throws {
        XCTAssertEqual(try halfway("linear 200ms", "linear 400ms"), "linear 300ms")
        XCTAssertEqual(try halfway(".linear(duration: 0.2)", ".linear(duration: 0.4)"), ".linear(duration: 0.3)")
    }

    func testRoundingSurvivesAParseRoundTrip() throws {
        let text = try XCTUnwrap(try halfway(
            ".spring(response: 0.3333, dampingFraction: 0.7777)", ".spring(response: 0.4, dampingFraction: 0.8)"))
        let back = try parsed(text).spec
        guard case let .spring(response, ratio) = back else { return XCTFail("spring") }
        XCTAssertEqual(response, (0.3333 + 0.4) / 2, accuracy: 6e-5)
        XCTAssertEqual(ratio, (0.7777 + 0.8) / 2, accuracy: 6e-5)
    }

    func testMixedKindsGiveNil() throws {
        XCTAssertNil(try halfway(".spring(response: 0.35, dampingFraction: 0.8)", "ease-out 300ms"))
        XCTAssertNil(try halfway("linear 300ms", "ease-out 300ms"))
    }

    func testNilWhenTheMiddleIsAToFourPlaces() throws {
        XCTAssertNil(try halfway("linear 300ms", "linear 300.04ms"), "The middle, 0.30002, rounds back to A")
        XCTAssertNil(try halfway(".spring(response: 0.35, dampingFraction: 0.8)", ".spring(response: 0.35, dampingFraction: 0.8)"))
        XCTAssertNotNil(try halfway("linear 300ms", "linear 300.4ms"))
    }
}

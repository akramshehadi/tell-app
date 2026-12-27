import SwiftUI
import XCTest
@testable import TellCore

final class SpecParserTests: XCTestCase {
    private func parsed(_ text: String, file: StaticString = #filePath, line: UInt = #line) -> ParsedSpec? {
        switch SpecParser.parse(text) {
        case let .success(value): return value
        case let .failure(error):
            XCTFail("Could not parse \(text): \(error.message)", file: file, line: line)
            return nil
        }
    }

    private func failure(_ text: String, file: StaticString = #filePath, line: UInt = #line) -> SpecParseError? {
        switch SpecParser.parse(text) {
        case let .success(value):
            XCTFail("Expected an error for \(text), got \(value.spec)", file: file, line: line)
            return nil
        case let .failure(error):
            XCTAssertFalse(error.message.isEmpty, file: file, line: line)
            XCTAssertTrue(error.message.hasSuffix("."), "Errors are sentences: \(error.message)", file: file, line: line)
            return error
        }
    }

    // MARK: Table rows, SwiftUI

    func testSpringResponseDampingFraction() {
        let result = parsed(".spring(response: 0.35, dampingFraction: 0.8)")
        assertSpring(result?.spec, response: 0.35, ratio: 0.8)
        XCTAssertEqual(result?.dialect, .swiftUI)
        XCTAssertNil(result?.note)
    }

    func testSpringDurationBounce() {
        assertSpring(parsed(".spring(duration: 0.5, bounce: 0.3)")?.spec, response: 0.5, ratio: 0.7)
        assertSpring(parsed("Spring(duration: 0.5, bounce: 0.3)")?.spec, response: 0.5, ratio: 0.7)
    }

    func testBounceMappingMatchesSwiftUISpring() {
        for bounce in [-0.5, -0.2, 0, 0.3, 0.9] {
            let apple = Spring(duration: 0.6, bounce: bounce)
            assertSpring(parsed(".spring(duration: 0.6, bounce: \(bounce))")?.spec,
                         response: apple.response, ratio: apple.dampingRatio, accuracy: 1e-9)
        }
    }

    func testBareSpringIsSwiftUIDefault() {
        assertSpring(parsed(".spring")?.spec, response: 0.5, ratio: 1)
        assertSpring(parsed(".spring()")?.spec, response: 0.5, ratio: 1)
    }

    func testPartialSpringUsesSwiftUIDefaults() {
        assertSpring(parsed(".spring(response: 0.3)")?.spec, response: 0.3, ratio: 0.825)
        assertSpring(parsed(".spring(duration: 0.4)")?.spec, response: 0.4, ratio: 1)
    }

    func testPresets() {
        let expected: [(String, Spring)] = [(".smooth", .smooth), (".snappy", .snappy), (".bouncy", .bouncy)]
        for (text, spring) in expected {
            assertSpring(parsed(text)?.spec, response: spring.response, ratio: spring.dampingRatio)
            assertSpring(parsed("Animation\(text)")?.spec, response: spring.response, ratio: spring.dampingRatio)
        }
        let bouncy = Spring.bouncy(duration: 0.4, extraBounce: 0.1)
        assertSpring(parsed(".bouncy(duration: 0.4, extraBounce: 0.1)")?.spec, response: bouncy.response, ratio: bouncy.dampingRatio)
        let smooth = Spring.smooth(duration: 0.3, extraBounce: 0)
        assertSpring(parsed(".smooth(duration: 0.3)")?.spec, response: smooth.response, ratio: smooth.dampingRatio)
        let snappy = Spring.snappy(duration: 0.5, extraBounce: 0.2)
        assertSpring(parsed(".snappy(extraBounce: 0.2)")?.spec, response: snappy.response, ratio: snappy.dampingRatio)
    }

    func testInteractiveSpring() {
        assertSpring(parsed(".interactiveSpring")?.spec, response: 0.15, ratio: 0.86)
        assertSpring(parsed(".interactiveSpring()")?.spec, response: 0.15, ratio: 0.86)
        assertSpring(parsed(".interactiveSpring(response: 0.2, dampingFraction: 0.7)")?.spec, response: 0.2, ratio: 0.7)
        assertSpring(parsed(".interactiveSpring(response: 0.2, dampingFraction: 0.7, blendDuration: 0.25)")?.spec, response: 0.2, ratio: 0.7)
    }

    func testInterpolatingSpring() {
        let response = 2 * Double.pi / (170.0).squareRoot()
        let ratio = 26 / (2 * (170.0).squareRoot())
        assertSpring(parsed(".interpolatingSpring(mass: 1, stiffness: 170, damping: 26)")?.spec, response: response, ratio: ratio)
        assertSpring(parsed(".interpolatingSpring(stiffness: 170, damping: 26)")?.spec, response: response, ratio: ratio)
        let heavy = parsed(".interpolatingSpring(mass: 2, stiffness: 400, damping: 40, initialVelocity: 3)")
        assertSpring(heavy?.spec, response: 2 * Double.pi / (200.0).squareRoot(), ratio: 40 / (2 * (800.0).squareRoot()))
    }

    func testEasingWithDefaultDuration() {
        assertBezier(parsed(".easeIn")?.spec, [0.42, 0, 1, 1], duration: 0.35)
        assertBezier(parsed(".easeOut")?.spec, [0, 0, 0.58, 1], duration: 0.35)
        assertBezier(parsed(".easeInOut")?.spec, [0.42, 0, 0.58, 1], duration: 0.35)
        XCTAssertEqual(parsed(".linear")?.spec, .linear(duration: 0.35))
    }

    func testEasingWithDuration() {
        assertBezier(parsed(".easeIn(duration: 0.3)")?.spec, [0.42, 0, 1, 1], duration: 0.3)
        assertBezier(parsed(".easeOut(duration: 0.3)")?.spec, [0, 0, 0.58, 1], duration: 0.3)
        assertBezier(parsed(".easeInOut(duration: 0.3)")?.spec, [0.42, 0, 0.58, 1], duration: 0.3)
        XCTAssertEqual(parsed(".linear(duration: 0.3)")?.spec, .linear(duration: 0.3))
    }

    func testTimingCurve() {
        let result = parsed(".timingCurve(0.2, 0, 0, 1, duration: 0.4)")
        assertBezier(result?.spec, [0.2, 0, 0, 1], duration: 0.4)
        XCTAssertEqual(result?.dialect, .swiftUI)
    }

    // MARK: Table rows, CSS

    func testCubicBezierEitherOrder() {
        let first = parsed("cubic-bezier(0.4, 0, 0.2, 1) 300ms")
        assertBezier(first?.spec, [0.4, 0, 0.2, 1], duration: 0.3)
        XCTAssertEqual(first?.dialect, .css)
        assertBezier(parsed("300ms cubic-bezier(0.4, 0, 0.2, 1)")?.spec, [0.4, 0, 0.2, 1], duration: 0.3)
        assertBezier(parsed("cubic-bezier(0.4, 0, 0.2, 1) 0.3s")?.spec, [0.4, 0, 0.2, 1], duration: 0.3)
    }

    func testCSSKeywords() {
        assertBezier(parsed("ease 200ms")?.spec, [0.25, 0.1, 0.25, 1], duration: 0.2)
        assertBezier(parsed("ease-in 200ms")?.spec, [0.42, 0, 1, 1], duration: 0.2)
        assertBezier(parsed("ease-out 200ms")?.spec, [0, 0, 0.58, 1], duration: 0.2)
        assertBezier(parsed("ease-in-out 200ms")?.spec, [0.42, 0, 0.58, 1], duration: 0.2)
        XCTAssertEqual(parsed("linear 200ms")?.spec, .linear(duration: 0.2))
        XCTAssertEqual(parsed("0.2s linear")?.spec, .linear(duration: 0.2))
    }

    func testCSSKeywordWithoutDurationAsksForOne() {
        for text in ["ease", "ease-in", "ease-out", "ease-in-out", "linear", "cubic-bezier(0.4, 0, 0.2, 1)"] {
            let error = failure(text)
            XCTAssertTrue(error?.message.contains("duration") == true, "\(text): \(error?.message ?? "")")
            XCTAssertNotNil(error?.suggestion)
        }
    }

    // MARK: Table rows, object and shorthand

    func testPhysicalObject() {
        let response = 2 * Double.pi / (300.0).squareRoot()
        let ratio = 30 / (2 * (300.0).squareRoot())
        let full = parsed("{ type: \"spring\", stiffness: 300, damping: 30, mass: 1 }")
        assertSpring(full?.spec, response: response, ratio: ratio)
        XCTAssertEqual(full?.dialect, .object)
        assertSpring(parsed("stiffness: 300, damping: 30")?.spec, response: response, ratio: ratio)
        assertSpring(parsed("{stiffness:300,damping:30}")?.spec, response: response, ratio: ratio)
        assertSpring(parsed("transition={{ type: 'spring', stiffness: 400, damping: 20, mass: 2 }}")?.spec,
                     response: 2 * Double.pi / (200.0).squareRoot(), ratio: 20 / (2 * (800.0).squareRoot()))
    }

    func testDurationAloneIsEaseInOutWithANote() {
        for text in ["300ms", "0.3s", ".3s", "300 ms"] {
            let result = parsed(text)
            assertBezier(result?.spec, [0.42, 0, 0.58, 1], duration: 0.3)
            XCTAssertEqual(result?.dialect, .shorthand)
            XCTAssertTrue(result?.note?.contains("ease-in-out") == true, text)
        }
    }

    // MARK: Forgiveness

    func testWhitespaceDotPrefixesAndPunctuation() {
        let expected = (0.35, 0.8)
        for text in [
            "  .spring( response : 0.35 ,dampingFraction:0.8 )  ",
            "spring(response: 0.35, dampingFraction: 0.8)",
            "Animation.spring(response: 0.35, dampingFraction: 0.8)",
            ".spring(response: 0.35, dampingFraction: 0.8);",
            ".spring(response: 0.35, dampingFraction: 0.8),",
            ".spring(response: 0.35, dampingFraction: 0.8),;\n",
            ".spring(\n    response: 0.35,\n    dampingFraction: 0.8\n)",
            "withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { open.toggle() }",
            "withAnimation(Animation.spring(response: 0.35, dampingFraction: 0.8)) {",
            ".animation(.spring(response: 0.35, dampingFraction: 0.8), value: isOpen)",
        ] {
            assertSpring(parsed(text)?.spec, response: expected.0, ratio: expected.1)
        }
    }

    func testWrappersAroundOtherForms() {
        assertBezier(parsed(".animation(.easeInOut(duration: 0.2), value: x)")?.spec, [0.42, 0, 0.58, 1], duration: 0.2)
        XCTAssertEqual(parsed("withAnimation(.linear) { x = 1 }")?.spec, .linear(duration: 0.35))
        assertBezier(parsed("transition: transform 0.3s cubic-bezier(0.4, 0, 0.2, 1);")?.spec, [0.4, 0, 0.2, 1], duration: 0.3)
        assertBezier(parsed("transition: transform 300ms ease-out;")?.spec, [0, 0, 0.58, 1], duration: 0.3)
        assertBezier(parsed("animation-timing-function: ease-in-out; animation-duration: 0.4s")?.spec, [0.42, 0, 0.58, 1], duration: 0.4)
    }

    func testCSSTransitionWithoutCurveUsesCSSDefault() {
        let result = parsed("transition: transform 0.3s")
        assertBezier(result?.spec, [0.25, 0.1, 0.25, 1], duration: 0.3)
        XCTAssertEqual(result?.dialect, .css)
        XCTAssertNotNil(result?.note)
    }

    func testFirstOfSeveralTransitionsWins() {
        let result = parsed("transition: opacity 0.2s ease, transform 0.4s ease-out")
        assertBezier(result?.spec, [0.25, 0.1, 0.25, 1], duration: 0.2)
        XCTAssertTrue(result?.note?.contains("first of 2") == true)
    }

    func testCSSDelayIsIgnoredWithANote() {
        let result = parsed("ease-in 200ms 50ms")
        assertBezier(result?.spec, [0.42, 0, 1, 1], duration: 0.2)
        XCTAssertTrue(result?.note?.contains("delay") == true)
    }

    // MARK: Trailing modifiers

    func testTrailingModifiersAreNamedInANote() {
        let result = parsed(".spring(response: 0.35, dampingFraction: 0.8).delay(0.2).speed(2)")
        assertSpring(result?.spec, response: 0.35, ratio: 0.8)
        XCTAssertEqual(result?.note, "Ignores .delay and .speed.")
        XCTAssertEqual(parsed(".easeInOut(duration: 0.3).repeatForever(autoreverses: false)")?.note, "Ignores .repeatForever.")
        XCTAssertEqual(parsed(".smooth.repeatCount(3).delay(1).speed(2)")?.note, "Ignores .repeatCount, .delay and .speed.")
        XCTAssertEqual(parsed("Animation.easeOut(duration: 0.3) . delay(0.1)")?.note, "Ignores .delay.")
    }

    func testModifiersInsideAWrapperAreNamedToo() {
        let result = parsed(".animation(.spring(response: 0.4, dampingFraction: 0.7).delay(0.1), value: open)")
        assertSpring(result?.spec, response: 0.4, ratio: 0.7)
        XCTAssertEqual(result?.note, "Ignores .delay.")
    }

    func testOtherTrailingTextGetsAGenericNote() {
        XCTAssertEqual(parsed(".spring(response: 0.35, dampingFraction: 0.8) then fade")?.note, "Ignores the text after the animation.")
        XCTAssertEqual(parsed(".easeIn(duration: 0.3).foo(1)")?.note, "Ignores .foo.")
    }

    func testWrappersAndPlainAnimationsHaveNoNote() {
        XCTAssertNil(parsed(".spring(response: 0.35, dampingFraction: 0.8)")?.note)
        XCTAssertNil(parsed("withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { open.toggle() }")?.note)
        XCTAssertNil(parsed(".animation(.easeInOut(duration: 0.3), value: open)")?.note)
        XCTAssertNil(parsed(".smooth;")?.note)
    }

    // MARK: Limits

    func testSpringThatSettlesInOverTenSecondsIsRejected() {
        let slow = ".spring(response: 3, dampingFraction: 0.05)"
        let error = failure(slow)
        XCTAssertTrue(error?.message.contains("10 s") == true, error?.message ?? "")
        XCTAssertTrue(error?.message.hasPrefix("That spring takes") == true, error?.message ?? "")
        XCTAssertNotNil(error?.suggestion)
        XCTAssertNotNil(failure(".interpolatingSpring(mass: 1, stiffness: 10, damping: 0.1)"))
        XCTAssertNotNil(failure("{ type: \"spring\", stiffness: 10, damping: 0.05 }"))
        XCTAssertNotNil(failure(".spring(duration: 4, bounce: 0.95)"))
    }

    func testSpringThatSettlesInTenSecondsOrLessIsAccepted() {
        let result = parsed(".spring(response: 0.6, dampingFraction: 0.3)")
        XCTAssertLessThanOrEqual(result?.spec.settlingDuration ?? 99, 10)
    }

    func testDurationErrorSuggestsADurationNotASpringResponse() {
        XCTAssertEqual(failure("cubic-bezier(0.4, 0, 0.2, 1) 20s")?.suggestion, "Try a duration like 300ms.")
        XCTAssertEqual(failure("linear 0ms")?.suggestion, "Try a duration like 300ms.")
        XCTAssertEqual(failure(".easeInOut(duration: 40)")?.suggestion, "Try a duration like 0.3.")
        XCTAssertEqual(failure(".spring(duration: 40, bounce: 0.2)")?.suggestion, "Try a duration like 0.3.")
        XCTAssertEqual(failure(".spring(response: 40, dampingFraction: 0.8)")?.suggestion, "Try a value like 0.35.")
    }

    // MARK: Errors

    func testErrorsAreSentencesWithSuggestions() {
        let unreadable = failure("make it feel nice")
        XCTAssertEqual(unreadable?.message, "I could not read that as an animation.")
        XCTAssertEqual(unreadable?.suggestion,
                       "Try .spring(response: 0.35, dampingFraction: 0.8) or cubic-bezier(0.4, 0, 0.2, 1) 300ms")
    }

    func testBezierWithTheWrongCountSaysHowManyNumbersItHas() {
        let three = failure("cubic-bezier(0.4, 0, 0.2) 300ms")
        XCTAssertEqual(three?.message, "cubic-bezier takes four numbers. This has 3.")
        XCTAssertEqual(three?.suggestion, "Try cubic-bezier(0.4, 0, 0.2, 1) 300ms")
        let many = "cubic-bezier(" + Array(repeating: "0.25", count: 13).joined(separator: ", ") + ")"
        XCTAssertEqual(failure(many)?.message, "cubic-bezier takes four numbers. This has 13.")
        XCTAssertEqual(failure("cubic-bezier(0.4, 0.2, 1, 0, 1) 300ms")?.message, "cubic-bezier takes four numbers. This has 5.")
    }

    func testSpecificMessages() {
        XCTAssertEqual(failure(".spring(response: 0.35, dampingFraction: 0)")?.message, "dampingFraction must be above 0.")
        XCTAssertEqual(failure(".spring(response: 0, dampingFraction: 0.8)")?.message, "response must be between 0.01 and 10 seconds.")
        XCTAssertEqual(failure("cubic-bezier(1.5, 0, 0.2, 1) 300ms")?.message, "The x control points of a curve must be between 0 and 1.")
        XCTAssertEqual(failure("300")?.message, "A duration needs a unit.")
    }

    func testMalformedInputs() {
        let malformed = [
            "",
            "   ",
            "hello",
            ".spring(response: abc, dampingFraction: 0.8)",
            ".spring(response: 0.35, dampingFraction: -0.5)",
            ".spring(response: -1, dampingFraction: 0.8)",
            ".spring(response: 11, dampingFraction: 0.8)",
            ".spring(response: 0.35, dampingFraction: 11)",
            ".spring(response: 0.35, dampingFraction: 0.001)",
            ".spring(response: 0.35, bounce: 0.2)",
            ".spring(0.35, 0.8)",
            ".spring(response: 0.35, dampingFraction: 0.8",
            ".spring(duration: 0.5, bounce: 1)",
            ".spring(duration: 0.5, bounce: -1)",
            ".spring(speed: 2)",
            ".spring(response: nan, dampingFraction: 0.8)",
            ".spring(response: inf, dampingFraction: 0.8)",
            ".spring(response: 1e999, dampingFraction: 0.8)",
            ".easeIn(duration: 0)",
            ".easeInOut(duration: 20)",
            ".timingCurve(0.2, 0, 1, duration: 0.4)",
            ".timingCurve(1.2, 0, 0, 1, duration: 0.4)",
            ".interpolatingSpring(stiffness: 170)",
            ".interpolatingSpring(stiffness: 0, damping: 26)",
            "cubic-bezier(0.4, 0, 0.2) 300ms",
            "cubic-bezier(-0.1, 0, 0.2, 1) 300ms",
            "cubic-bezier(0.4, 0, 2, 1) 300ms",
            "cubic-bezier(a, b, c, d) 300ms",
            "cubic-bezier() 300ms",
            "ease 5ms",
            "ease 20s",
            "ease -3s",
            "steps(4) 300ms",
            "0ms",
            "1e999ms",
            "stiffness: 300",
            "{ type: \"tween\", stiffness: 300, damping: 30 }",
            "stiffness: 0, damping: 30",
            "stiffness: 300, damping: -2",
            "stiffness: 1, damping: 100000",
        ]
        XCTAssertGreaterThanOrEqual(malformed.count, 15)
        for text in malformed {
            _ = failure(text)
        }
    }

    // MARK: Fuzz

    func testFuzzDoesNotCrashAndOnlyAcceptsLegalSpecs() {
        var rng = SeededGenerator(seed: 2026)
        let fragments = [
            ".spring", "(", ")", "response:", "dampingFraction:", "duration:", "bounce:", "0.35", "0.8", "-1", "1e400", "nan",
            "cubic-bezier", "ms", "s", "ease", "ease-in-out", "linear", ".smooth", ".timingCurve", "stiffness:", "damping:",
            "{", "}", ",", ";", " ", "transition:", "withAnimation", "Spring", "300", ".", "-", "\"", "'", "Animation.", "\u{1F600}", "\n",
        ]
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:;(){}[]-+*/\\\"'!@#$%^&_=<>?~`")
        var accepted = 0
        for _ in 0..<5000 {
            var text = ""
            for _ in 0..<Int.random(in: 0...12, using: &rng) {
                if Bool.random(using: &rng) {
                    text += fragments.randomElement(using: &rng)!
                } else {
                    text.append(alphabet.randomElement(using: &rng)!)
                }
            }
            if case let .success(result) = SpecParser.parse(text) {
                accepted += 1
                assertLegal(result.spec, text)
            }
        }
        XCTAssertGreaterThan(accepted, 0, "The fuzz alphabet should reach the accepting paths too")
    }

    private func assertLegal(_ spec: MotionSpec, _ text: String) {
        switch spec {
        case let .spring(response, ratio):
            XCTAssertTrue((0.01...10).contains(response) && (0.01...10).contains(ratio), text)
        case let .bezier(x1, y1, x2, y2, duration):
            XCTAssertTrue((0...1).contains(x1) && (0...1).contains(x2) && y1.isFinite && y2.isFinite, text)
            XCTAssertTrue((0.01...10).contains(duration), text)
        case let .linear(duration):
            XCTAssertTrue((0.01...10).contains(duration), text)
        }
    }

    func testFuzzOfArbitraryUnicodeDoesNotCrash() {
        var rng = SeededGenerator(seed: 7)
        for _ in 0..<5000 {
            let scalars = (0..<Int.random(in: 0...40, using: &rng)).compactMap { _ in
                Unicode.Scalar(UInt32.random(in: 0...0x2FFF, using: &rng))
            }
            var text = ""
            text.unicodeScalars.append(contentsOf: scalars)
            _ = SpecParser.parse(text)
        }
    }
}

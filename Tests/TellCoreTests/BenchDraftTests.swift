import XCTest
@testable import TellCore

final class BenchDraftTests: XCTestCase {
    private let spring = ".spring(response: 0.35, dampingFraction: 0.8)"
    private let other = ".spring(response: 0.30, dampingFraction: 0.8)"

    func testReadyWhenBothParseAndDiffer() {
        let draft = BenchDraft(aText: spring, bText: other)
        XCTAssertEqual(draft.readiness, .ready)
        XCTAssertNotNil(draft.gap)
    }

    func testBlockedWhenAIsUnreadable() {
        let draft = BenchDraft(aText: "nonsense", bText: other)
        XCTAssertEqual(draft.readiness, .blocked(reason: "Fix spec A to begin."))
        XCTAssertNil(draft.gap)
    }

    func testBlockedWhenBIsUnreadableInTellButNotInLimit() {
        var draft = BenchDraft(aText: spring, bText: "nonsense")
        XCTAssertEqual(draft.readiness, .blocked(reason: "Fix spec B to begin."))
        draft.mode = .limit
        XCTAssertEqual(draft.readiness, .ready, "Limit has no B")
    }

    func testEmptyFieldsAskCalmlyInsteadOfReportingAnError() {
        XCTAssertEqual(BenchDraft().readiness, .blocked(reason: "Add an animation to A."))
        XCTAssertEqual(BenchDraft(aText: "  \n ", bText: other).readiness, .blocked(reason: "Add an animation to A."))
        XCTAssertEqual(BenchDraft(aText: spring).readiness, .blocked(reason: "Add an animation to B."))
        XCTAssertEqual(BenchDraft(mode: .limit, aText: spring).readiness, .ready, "Limit has no B to fill")
        XCTAssertTrue(BenchDraft.isEmpty(" \t"))
        XCTAssertFalse(BenchDraft.isEmpty("x"))
    }

    func testSameMotionIsBlockedEvenWhenWrittenTwoWays() {
        let draft = BenchDraft(aText: ".easeInOut(duration: 0.3)", bText: "cubic-bezier(0.42, 0, 0.58, 1) 300ms")
        XCTAssertEqual(
            draft.readiness,
            .blocked(reason: "A and B are the same motion. There is nothing to tell apart."))
    }

    func testLinearAndAStraightBezierAreTheSameMotion() {
        let draft = BenchDraft(aText: "linear 300ms", bText: "cubic-bezier(0, 0, 1, 1) 300ms")
        XCTAssertEqual(
            draft.readiness,
            .blocked(reason: "A and B are the same motion. There is nothing to tell apart."))
    }

    func testSameMotionDoesNotBlockLimit() {
        let draft = BenchDraft(mode: .limit, aText: spring, bText: spring)
        XCTAssertEqual(draft.readiness, .ready)
    }

    func testBounceNeedsASpring() {
        let curve = BenchDraft(mode: .limit, aText: "ease-out 300ms", limitDimension: .bounce)
        XCTAssertEqual(curve.readiness, .blocked(reason: "Bounce needs a spring."))
        let spring = BenchDraft(mode: .limit, aText: self.spring, limitDimension: .bounce)
        XCTAssertEqual(spring.readiness, .ready)
        let duration = BenchDraft(mode: .limit, aText: "ease-out 300ms", limitDimension: .duration)
        XCTAssertEqual(duration.readiness, .ready)
    }

    func testBounceOnAnAlmostUndampedSpringHasNoRoom() {
        let draft = BenchDraft(mode: .limit, aText: ".spring(response: 0.3, dampingFraction: 0.05)", limitDimension: .bounce)
        guard case .blocked = draft.readiness else { return XCTFail("Expected blocked") }
    }

    func testPasteOfTwoParsingLinesFillsBoth() {
        var draft = BenchDraft(aText: "old a", bText: "old b")
        draft.paste("  \(spring)  \r\n\n\(other)\n", into: .b)
        XCTAssertEqual(draft.aText, spring)
        XCTAssertEqual(draft.bText, other)
    }

    func testPasteOfTwoLinesWhereOneDoesNotParseGoesIntoTheNamedField() {
        var draft = BenchDraft(aText: "keep", bText: "old b")
        draft.paste("\(spring)\nnot a spec", into: .b)
        XCTAssertEqual(draft.aText, "keep")
        XCTAssertEqual(draft.bText, "\(spring) not a spec")
    }

    func testPasteCollapsesAWrappedSpringIntoOneLine() {
        var draft = BenchDraft()
        draft.paste("\n  .spring(response: 0.35,\n          dampingFraction: 0.8)\n", into: .a)
        XCTAssertEqual(draft.aText, ".spring(response: 0.35, dampingFraction: 0.8)")
        XCTAssertEqual(draft.bText, "")
        guard case .success = draft.a else { return XCTFail("The collapsed text should parse") }
    }

    func testPasteOfSingleLineReplacesTheField() {
        var draft = BenchDraft(aText: "x", bText: "y")
        draft.paste(" hello ", into: .a)
        XCTAssertEqual(draft.aText, "hello")
        XCTAssertEqual(draft.bText, "y")
    }

    func testStimulusKindRoundTripsAsAString() throws {
        let data = try JSONEncoder().encode(BenchDraft(stimulus: .sheet))
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))
        XCTAssertTrue(json.contains("\"sheet\""))
        XCTAssertEqual(try JSONDecoder().decode(BenchDraft.self, from: data).stimulus, .sheet)
        XCTAssertEqual(StimulusKind.allCases.map(\.rawValue), ["slide", "sheet", "scale"])
    }

    func testBenchOpensOnTheFirstExampleWhenNothingWasSaved() {
        let first = Examples.all[0]
        let opened = BenchDraft.opening(saved: nil, rounds: 24)
        XCTAssertEqual(opened.aText, first.aText)
        XCTAssertEqual(opened.bText, first.bText)
        XCTAssertEqual(opened.rounds, 24)
        XCTAssertEqual(opened.readiness, .ready)
    }

    func testBenchNeverOpensBlankFromASavedBlankDraft() {
        let saved = BenchDraft(mode: .tell, aText: "", bText: " \n", stimulus: .sheet)
        XCTAssertTrue(saved.isBlank)
        let opened = BenchDraft.opening(saved: saved, rounds: 12)
        XCTAssertEqual(opened.readiness, .ready, "a returning user must be able to begin")
        XCTAssertEqual(opened.aText, Examples.all[0].aText)
        XCTAssertEqual(opened.stimulus, .sheet, "the rest of what was saved is kept")
    }

    func testBenchKeepsWhatWasSavedWhenThereIsAnyText() {
        let half = BenchDraft(aText: "", bText: other)
        XCTAssertFalse(half.isBlank)
        XCTAssertEqual(BenchDraft.opening(saved: half, rounds: 12), half)
        let full = BenchDraft(aText: spring, bText: other, rounds: 12)
        XCTAssertEqual(BenchDraft.opening(saved: full, rounds: 24).rounds, 24)
        XCTAssertEqual(BenchDraft.opening(saved: full, rounds: 24).aText, spring)
    }
}

final class ExamplesTests: XCTestCase {
    func testNamesMatchTheSpecInOrder() {
        XCTAssertEqual(Examples.all.map(\.name), [
            "50 ms apart", "Snappy or smooth", "A little more bounce",
            "Standard curve or ease-out", "Can anyone tell? (10 ms)",
        ])
    }

    func testEveryExampleParsesAndIsReady() {
        for example in Examples.all {
            let draft = BenchDraft(aText: example.aText, bText: example.bText)
            XCTAssertEqual(draft.readiness, .ready, example.name)
            guard case .success = draft.a, case .success = draft.b else {
                XCTFail("\(example.name) does not parse")
                continue
            }
        }
    }

    func testFiftyMillisecondExampleIsFiftyMillisecondsApart() throws {
        let example = Examples.all[0]
        guard case let .success(a) = SpecParser.parse(example.aText), case let .success(b) = SpecParser.parse(example.bText) else {
            return XCTFail("parse")
        }
        XCTAssertEqual((b.spec.settlingDuration - a.spec.settlingDuration) * 1000, 50, accuracy: 0.01)
    }
}

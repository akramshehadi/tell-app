import AppKit
import SwiftUI
import TellCore

@MainActor
extension Snapshot {
    // MARK: Sample state

    static func shots() -> [Shot] {
        let small = CGSize(width: 860, height: 580), large = CGSize(width: 1600, height: 1000)
        var all: [Shot] = []
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            all += [
                Shot(name: "bench-\(mode)", dark: dark, model: { bench() }),
                Shot(name: "bench-empty-\(mode)", dark: dark, model: { AppModel() }),
                Shot(name: "test-\(mode)", dark: dark, restAt: 0.8, model: { test(playing: dark ? .b : .x, played: dark ? [.a, .x, .b] : [.a]) }),
                Shot(name: "reveal-can-\(mode)", dark: dark, phase: .infinity, model: { result(.can) }),
                Shot(name: "reveal-close-\(mode)", dark: dark, phase: .infinity, model: { result(.close) }),
                Shot(name: "reveal-guess-\(mode)", dark: dark, phase: .infinity, model: { result(.guess) }),
                Shot(name: "limit-test-\(mode)", dark: dark, model: { limitTest(played: [.a, .b]) }),
                Shot(name: "limit-test-blocked-\(mode)", dark: dark, model: { limitTest(played: []) }),
                Shot(name: "limit-result-\(mode)", dark: dark, phase: .infinity, model: { limitResult(.normal) }),
                Shot(name: "limit-floor-\(mode)", dark: dark, phase: .infinity, model: { limitResult(.floor) }),
                Shot(name: "limit-ceiling-\(mode)", dark: dark, phase: .infinity, model: { limitResult(.ceiling) }),
                Shot(name: "logbook-\(mode)", dark: dark, model: { logbook(empty: false) }),
                Shot(name: "logbook-open-\(mode)", dark: dark, phase: .infinity, model: { logbook(empty: false, opened: true) }),
                Shot(name: "logbook-empty-\(mode)", dark: dark, model: { logbook(empty: true) }),
                Shot(
                    name: "settings-\(mode)", size: CGSize(width: SettingsView.width, height: SettingsView.height), dark: dark,
                    model: { AppModel() }, view: { AnyView(SettingsView(model: AppModel())) }),
                Shot(
                    name: "help-\(mode)", size: CGSize(width: HelpView.width, height: 2300), dark: dark,
                    model: { AppModel() }, view: { AnyView(HelpView()) }),
            ]
        }
        all += [
            Shot(name: "bench-error-light", model: { bench(broken: true) }),
            Shot(name: "bench-overlong-light", model: { bench(overlong: true) }),
            Shot(name: "bench-limit-light", model: { bench(limit: true) }),
        ]
        for (suffix, size) in [("small", small), ("large", large)] {
            all += [
                Shot(name: "bench-\(suffix)", size: size, model: { bench() }),
                Shot(name: "bench-error-\(suffix)", size: size, model: { bench(broken: true) }),
                Shot(name: "test-\(suffix)", size: size, restAt: 0.8, model: { test(playing: .x, played: [.a]) }),
                Shot(name: "reveal-can-\(suffix)", size: size, phase: .infinity, model: { result(.can) }),
                Shot(name: "reveal-close-\(suffix)", size: size, phase: .infinity, model: { result(.close) }),
                Shot(name: "reveal-guess-\(suffix)", size: size, phase: .infinity, model: { result(.guess) }),
                Shot(name: "reveal-guess-\(suffix)-dark", size: size, dark: true, phase: .infinity, model: { result(.guess) }),
                Shot(name: "limit-test-\(suffix)", size: size, model: { limitTest(played: [.a, .b]) }),
                Shot(name: "limit-result-\(suffix)", size: size, phase: .infinity, model: { limitResult(.normal) }),
                Shot(name: "limit-floor-\(suffix)", size: size, phase: .infinity, model: { limitResult(.floor) }),
                Shot(name: "limit-ceiling-\(suffix)", size: size, phase: .infinity, model: { limitResult(.ceiling) }),
                Shot(name: "logbook-\(suffix)", size: size, model: { logbook(empty: false) }),
            ]
        }
        all += [
            Shot(name: "bench-limit-small", size: small, model: { bench(limit: true) }),
            Shot(name: "bench-overlong-small", size: small, model: { bench(overlong: true) }),
            Shot(name: "logbook-open-small", size: small, phase: .infinity, model: { logbook(empty: false, opened: true) }),
            Shot(name: "logbook-open-large", size: large, phase: .infinity, model: { logbook(empty: false, opened: true) }),
        ]
        return all
    }

    /// The saved cards, written beside the screens.
    static func writeCards(into url: URL) {
        for (name, entry) in [("card-tell", tellEntry(.can)), ("card-limit", limitEntry(day: 0, .normal))] {
            do {
                try CardRenderer.png(for: entry).write(to: url.appendingPathComponent("\(name).png"))
                print("wrote", name)
            } catch { print("failed", name, error) }
        }
    }

    static func spring(_ response: Double) -> String {
        ".spring(response: \(String(format: "%.2f", response)), dampingFraction: 0.8)"
    }

    static func spec(_ text: String) -> MotionSpec {
        guard case let .success(parsed) = SpecParser.parse(text) else { preconditionFailure("sample spec \(text) does not parse") }
        return parsed.spec
    }

    /// 192 characters and not a spec: the field has to hold it without it spilling onto its label.
    static let overlongSpec = "cubic-bezier(0.4, 0, 0.2" + String(repeating: ", 0.25", count: 28) + ")"

    static func bench(broken: Bool = false, overlong: Bool = false, limit: Bool = false) -> AppModel {
        let model = AppModel()
        model.draft.aText = overlong ? overlongSpec : spring(0.35)
        model.draft.bText = broken ? "cubic-bezier(0.4, 0, 0.2)" : spring(0.30)
        if limit { model.draft.mode = .limit }
        return model
    }

    static func tellSession(answered: Int) -> TellSession {
        var rng = SystemRandomNumberGenerator()
        var session = TellSession(a: spec(spring(0.35)), b: spec(spring(0.30)), rounds: 12, using: &rng)
        for index in 0..<answered {
            session.recordPlay(.x)
            try? session.answer(xIsA: index % 3 != 0, after: 2.4)
        }
        return session
    }

    static func test(playing: Stimulus?, played: Set<Stimulus>) -> AppModel {
        let model = AppModel()
        model.draft.aText = spring(0.35)
        model.draft.bText = spring(0.30)
        model.pose(screen: .tell, tell: tellSession(answered: 4), playing: playing, played: played)
        return model
    }

    enum LimitOutcome { case normal, floor, ceiling }

    /// A repeatable generator, so the sample staircases are the same every run.
    struct SplitMix: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    /// A person who feels a change of `limit` and above, and guesses below it. `.floor` never errs, `.ceiling` never gets it.
    static func limitSession(_ outcome: LimitOutcome, answering rounds: Int? = nil) -> LimitSession {
        var rng = SplitMix(state: 7)
        guard var session = try? LimitSession(reference: spec(spring(0.35)), dimension: .duration, using: &rng) else {
            preconditionFailure("sample limit session")
        }
        var coin = SplitMix(state: 11)
        var count = 0
        while let trial = session.current, count < (rounds ?? 1000) {
            let correct: Bool
            switch outcome {
            case .normal: correct = trial.delta > 0.12 || Bool.random(using: &coin)
            case .floor: correct = true
            case .ceiling: correct = false
            }
            let correctIsFirst = !trial.variantFirst   // duration: the reference is the right pick
            session.answer(firstWasMore: correct ? correctIsFirst : !correctIsFirst, using: &rng)
            count += 1
        }
        return session
    }

    static func limitTest(played: Set<Stimulus>) -> AppModel {
        let model = AppModel()
        model.draft.mode = .limit
        model.draft.aText = spring(0.35)
        model.pose(screen: .limit, limit: limitSession(.normal, answering: 8), played: played)
        return model
    }

    enum TellOutcome { case can, close, guess }

    static func tellEntry(_ outcome: TellOutcome, day: Int = 0) -> LogEntry {
        let guessing = outcome == .guess
        let aText = spring(guessing ? 0.30 : 0.35), bText = spring(guessing ? 0.31 : outcome == .close ? 0.32 : 0.30)
        let a = spec(aText), b = spec(bText)
        let outcomes: [Bool]
        switch outcome {
        case .can: outcomes = [true, true, true, true, true, true, false, true, true, true, true, true]
        case .close: outcomes = [true, true, false, true, true, false, true, true, true, false, true, true]
        case .guess: outcomes = [true, false, true, false, false, true, false, true, true, false, false, true]
        }
        let correct = outcomes.filter { $0 }.count
        let p = Stats.binomialTail(correct: correct, of: outcomes.count)
        let result = TellResult(
            correct: correct, rounds: outcomes.count, pValue: p, verdict: Verdict(pValue: p), gap: GapAnalysis.gap(a, b),
            medianAnswerSeconds: 2.4, outcomes: outcomes)
        return LogEntry(
            date: Date(timeIntervalSince1970: 1_767_000_000 - Double(day) * 86_400),
            kind: .tell(a: a, b: b, aText: aText, bText: bText, result: result), stimulus: "slide", refreshRate: 160)
    }

    static func result(_ outcome: TellOutcome) -> AppModel {
        let model = AppModel()
        model.pose(screen: .tellResult(tellEntry(outcome)))
        return model
    }

    static func limitEntry(day: Int, _ outcome: LimitOutcome = .normal) -> LogEntry {
        let result = limitSession(outcome).result
        guard let result else { preconditionFailure("sample limit session did not finish") }
        return LogEntry(
            date: Date(timeIntervalSince1970: 1_767_000_000 - Double(day) * 86_400),
            kind: .limit(reference: spec(spring(0.35)), referenceText: spring(0.35), result: result), stimulus: "slide", refreshRate: 160)
    }

    static func limitResult(_ outcome: LimitOutcome) -> AppModel {
        let model = AppModel()
        model.pose(screen: .limitResult(limitEntry(day: 0, outcome)))
        return model
    }

    static func logbook(empty: Bool, opened: Bool = false) -> AppModel {
        let model = AppModel()
        let entries = empty ? [] : [tellEntry(.can), limitEntry(day: 1), tellEntry(.guess, day: 2)]
        let book = Logbook(entries: entries)
        model.pose(screen: .logbook, logbook: book, selected: book.entries.dropFirst().first?.id, opened: opened ? book.entries.first : nil)
        return model
    }
}

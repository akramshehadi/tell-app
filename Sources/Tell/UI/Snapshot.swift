import AppKit
import SwiftUI
import TellCore

/// `-TellSnapshot <directory>`: renders each screen from fixed sample state to a PNG, light and dark, at the
/// design size and at the smallest and a large window, then exits. Nothing is shown and nothing is played.
@MainActor
enum Snapshot {
    private struct Shot {
        let name: String
        var size = CGSize(width: 1200, height: 780)
        var dark = false
        var phase: Double?
        var restAt: Double?
        let model: () -> AppModel
    }

    static func run(into directory: String) -> Never {
        guard UserDefaults.standard.string(forKey: AppPaths.overrideKey) != nil else {
            FileHandle.standardError.write(Data("-TellSnapshot needs -TellDataDirectory so nothing is written to the real data.\n".utf8))
            exit(2)
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        let url = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        _ = AppModel()   // writes the settings, so later models are not on a first launch
        for shot in shots() {
            guard let png = render(shot) else { print("failed", shot.name); continue }
            try? png.write(to: url.appendingPathComponent("\(shot.name).png"))
            print("wrote", shot.name)
        }
        exit(0)
    }

    // MARK: Rendering

    private static func render(_ shot: Shot) -> Data? {
        let model = shot.model()
        let theme = shot.dark ? Theme.dark : Theme.light
        let root = ContentView(model: model)
            .environment(\.frozenPhase, shot.phase)
            .overlay(alignment: .top) { FakeTitleBar(title: title(model), theme: theme, width: shot.size.width) }
            .frame(width: shot.size.width, height: shot.size.height)
        let host = NSHostingView(rootView: root)
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: shot.size), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        window.contentView = host
        window.setFrame(CGRect(origin: .zero, size: shot.size), display: false)
        host.frame = CGRect(origin: .zero, size: shot.size)
        spin(0.5)
        if let rest = shot.restAt {
            model.stage.rest(at: rest)
            spin(0.1)
        }
        host.layoutSubtreeIfNeeded()
        let scale = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(shot.size.width) * scale, pixelsHigh: Int(shot.size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
            bitsPerPixel: 0)
        else { return nil }
        rep.size = shot.size
        host.cacheDisplay(in: host.bounds, to: rep)
        return rep.representation(using: .png, properties: [:])
    }

    private static func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private static func title(_ model: AppModel) -> String {
        switch model.screen {
        case .bench: return "Tell \u{2014} Bench"
        case .tell, .limit: return "Tell \u{2014} Test"
        case .tellResult, .limitResult: return "Tell \u{2014} Result"
        case .logbook: return "Tell \u{2014} Logbook"
        }
    }

    // MARK: Sample state

    private static func shots() -> [Shot] {
        let small = CGSize(width: 860, height: 580), large = CGSize(width: 1600, height: 1000)
        var all: [Shot] = []
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            all += [
                Shot(name: "bench-\(mode)", dark: dark, model: { bench() }),
                Shot(name: "test-\(mode)", dark: dark, restAt: 0.8, model: { test(playing: dark ? .b : .x, played: dark ? [.a, .x, .b] : [.a]) }),
                Shot(name: "reveal-can-\(mode)", dark: dark, phase: .infinity, model: { result(guessing: false) }),
                Shot(name: "reveal-guess-\(mode)", dark: dark, phase: .infinity, model: { result(guessing: true) }),
                Shot(name: "limit-test-\(mode)", dark: dark, model: { limitTest() }),
                Shot(name: "limit-result-\(mode)", dark: dark, model: { limitResult() }),
                Shot(name: "logbook-\(mode)", dark: dark, model: { logbook(empty: false) }),
                Shot(name: "logbook-empty-\(mode)", dark: dark, model: { logbook(empty: true) }),
            ]
        }
        all.append(Shot(name: "bench-error-light", model: { bench(broken: true) }))
        for (suffix, size) in [("small", small), ("large", large)] {
            all += [
                Shot(name: "bench-\(suffix)", size: size, model: { bench() }),
                Shot(name: "bench-error-\(suffix)", size: size, model: { bench(broken: true) }),
                Shot(name: "test-\(suffix)", size: size, restAt: 0.8, model: { test(playing: .x, played: [.a]) }),
                Shot(name: "reveal-can-\(suffix)", size: size, phase: .infinity, model: { result(guessing: false) }),
                Shot(name: "reveal-guess-\(suffix)", size: size, dark: true, phase: .infinity, model: { result(guessing: true) }),
                Shot(name: "limit-test-\(suffix)", size: size, model: { limitTest() }),
            ]
        }
        return all
    }

    private static func spring(_ response: Double) -> String {
        ".spring(response: \(String(format: "%.2f", response)), dampingFraction: 0.8)"
    }

    private static func spec(_ text: String) -> MotionSpec {
        guard case let .success(parsed) = SpecParser.parse(text) else { preconditionFailure("sample spec \(text) does not parse") }
        return parsed.spec
    }

    private static func bench(broken: Bool = false) -> AppModel {
        let model = AppModel()
        model.draft.aText = spring(0.35)
        model.draft.bText = broken ? "cubic-bezier(0.4, 0, 0.2)" : spring(0.30)
        return model
    }

    private static func tellSession(answered: Int) -> TellSession {
        var rng = SystemRandomNumberGenerator()
        var session = TellSession(a: spec(spring(0.35)), b: spec(spring(0.30)), rounds: 12, using: &rng)
        for index in 0..<answered {
            session.recordPlay(.x)
            try? session.answer(xIsA: index % 3 != 0, after: 2.4)
        }
        return session
    }

    private static func test(playing: Stimulus?, played: Set<Stimulus>) -> AppModel {
        let model = AppModel()
        model.draft.aText = spring(0.35)
        model.draft.bText = spring(0.30)
        model.pose(screen: .tell, tell: tellSession(answered: 4), playing: playing, played: played)
        return model
    }

    private static func limitTest() -> AppModel {
        let model = AppModel()
        var rng = SystemRandomNumberGenerator()
        model.draft.mode = .limit
        model.draft.aText = spring(0.35)
        model.pose(
            screen: .limit, limit: try? LimitSession(reference: spec(spring(0.35)), dimension: .duration, using: &rng),
            played: [.a, .b])
        return model
    }

    private static func tellEntry(guessing: Bool) -> LogEntry {
        let aText = spring(guessing ? 0.30 : 0.35), bText = spring(guessing ? 0.31 : 0.30)
        let a = spec(aText), b = spec(bText)
        let outcomes = guessing
            ? [true, false, true, false, false, true, false, true, true, false, false, true]
            : [true, true, true, true, true, true, false, true, true, true, true, true]
        let correct = outcomes.filter { $0 }.count
        let p = Stats.binomialTail(correct: correct, of: outcomes.count)
        let result = TellResult(
            correct: correct, rounds: outcomes.count, pValue: p, verdict: Verdict(pValue: p), gap: GapAnalysis.gap(a, b),
            medianAnswerSeconds: 2.4, outcomes: outcomes)
        return LogEntry(
            date: Date(timeIntervalSince1970: 1_767_000_000),
            kind: .tell(a: a, b: b, aText: aText, bText: bText, result: result), stimulus: "slide", refreshRate: 160)
    }

    private static func result(guessing: Bool) -> AppModel {
        let model = AppModel()
        model.pose(screen: .tellResult(tellEntry(guessing: guessing)))
        return model
    }

    private static func limitEntry(day: Int) -> LogEntry {
        let result = LimitResult(threshold: 0.12, dimension: .duration, trials: 31, reversals: 8, hitCeiling: false, hitFloor: false)
        return LogEntry(
            date: Date(timeIntervalSince1970: 1_767_000_000 - Double(day) * 86_400),
            kind: .limit(reference: spec(spring(0.35)), referenceText: spring(0.35), result: result), stimulus: "slide", refreshRate: 160)
    }

    private static func limitResult() -> AppModel {
        let model = AppModel()
        model.pose(screen: .limitResult(limitEntry(day: 0)))
        return model
    }

    private static func logbook(empty: Bool) -> AppModel {
        let model = AppModel()
        let entries = empty ? [] : [tellEntry(guessing: false), limitEntry(day: 2), tellEntry(guessing: true)]
        model.pose(screen: .logbook, logbook: Logbook(entries: entries))
        return model
    }
}

/// The real title bar is not part of the content view, so snapshots draw a stand-in to show the 40 pt it takes.
private struct FakeTitleBar: View {
    let title: String
    let theme: Theme
    let width: CGFloat

    var body: some View {
        ZStack {
            theme.bg
            HStack(spacing: 8) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { hex in
                    Circle().fill(Color(nsColor: NSColor(hex: UInt32(hex)))).frame(width: 12, height: 12)
                }
                Spacer()
            }
            .padding(.leading, 16)
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundColor(theme.mute)
        }
        .frame(width: width, height: Page.titleBar)
    }
}

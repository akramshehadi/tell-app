import AppKit

final class RootView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        StageView.background.setFill()
        bounds.fill()
    }
}

enum LaunchMode {
    case interactive
    case selftest(String)
    case overlay(String)
}

final class AppController: NSObject, NSApplicationDelegate {
    private enum Slot { case a, b, x }

    private let mode: LaunchMode
    private var window: NSWindow!
    private let stage = StageView(frame: NSRect(x: 0, y: 210, width: 900, height: 310))
    private let fieldA = NSTextField(string: ".spring(response: 0.35, dampingFraction: 0.8)")
    private let fieldB = NSTextField(string: ".spring(response: 0.30, dampingFraction: 0.8)")
    private let status = NSTextField(wrappingLabelWithString: "")
    private var monitor: Any?
    private var activity: NSObjectProtocol?

    private var session: Session
    private var xPlayed = false
    private var xDropped = false
    private var lastRefreshInterval: Double?
    private var scripted = false

    init(mode: LaunchMode) {
        self.mode = mode
        var rng = SystemRandomNumberGenerator()
        session = Session(using: &rng)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "frame-accurate animation")
        buildWindow()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, self.handle(e) else { return e }
            return nil
        }
        NSApp.activate(ignoringOtherApps: true)
        switch mode {
        case .interactive:
            setStatus("Trial 1 of \(session.trials.count). Play A, B and X (A, B, X or Space).")
        case .selftest(let path):
            scripted = true
            setStatus("Running self test...")
            watchdog(seconds: 40) { self.writeSelfTest(path: path, plays: [], note: "timed out: display link never completed") }
            after(0.8) { self.runSelfTest(path: path) }
        case .overlay(let path):
            scripted = true
            watchdog(seconds: 20) { print("overlay: timed out"); exit(2) }
            after(0.8) { self.runOverlay(path: path) }
        }
    }

    private func buildWindow() {
        let bg = StageView.background
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 520),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "ABX motion test (prototype)"
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = bg
        window.isReleasedWhenClosed = false
        if case .interactive = mode {} else { window.level = .floating }
        let content = RootView(frame: NSRect(x: 0, y: 0, width: 900, height: 520))
        window.contentView = content
        content.addSubview(stage)

        func addRow(_ name: String, _ field: NSTextField, y: CGFloat) {
            let l = NSTextField(labelWithString: name)
            l.frame = NSRect(x: 40, y: y + 2, width: 20, height: 20)
            l.textColor = .secondaryLabelColor
            field.frame = NSRect(x: 66, y: y, width: 794, height: 24)
            field.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
            field.target = self
            field.action = #selector(specCommitted)
            content.addSubview(l)
            content.addSubview(field)
        }
        addRow("A", fieldA, y: 160)
        addRow("B", fieldB, y: 124)

        status.frame = NSRect(x: 40, y: 50, width: 820, height: 56)
        status.textColor = .white
        status.font = NSFont.systemFont(ofSize: 15)
        content.addSubview(status)

        let hint = NSTextField(labelWithString: "A / B play   X or Space plays X   1 or Left: X is A   2 or Right: X is B   R restart")
        hint.frame = NSRect(x: 40, y: 18, width: 820, height: 18)
        hint.textColor = .tertiaryLabelColor
        hint.font = NSFont.systemFont(ofSize: 11)
        content.addSubview(hint)

        window.center()
        window.makeKeyAndOrderFront(nil)
        window.initialFirstResponder = stage
        window.makeFirstResponder(stage)
    }

    @objc private func specCommitted() { window.makeFirstResponder(stage) }

    private func setStatus(_ s: String) { status.stringValue = s }

    private func after(_ seconds: Double, _ f: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: f)
    }

    private func watchdog(seconds: Double, _ f: @escaping () -> Void) {
        after(seconds, f)
    }

    // MARK: keys

    private func handle(_ e: NSEvent) -> Bool {
        if window.firstResponder is NSText || scripted { return false }
        if !e.modifierFlags.intersection([.command, .control, .option]).isEmpty { return false }
        switch e.keyCode {
        case 123: answer(xIsA: true); return true
        case 124: answer(xIsA: false); return true
        default: break
        }
        switch e.charactersIgnoringModifiers?.lowercased() {
        case "a": play(.a)
        case "b": play(.b)
        case "x", " ": play(.x)
        case "1": answer(xIsA: true)
        case "2": answer(xIsA: false)
        case "r": restart()
        default: return false
        }
        return true
    }

    private func specs() -> (Curve, Curve)? {
        guard let a = SpecParser.parse(fieldA.stringValue) else { setStatus("Spec A does not parse."); return nil }
        guard let b = SpecParser.parse(fieldB.stringValue) else { setStatus("Spec B does not parse."); return nil }
        return (a, b)
    }

    private func play(_ slot: Slot) {
        guard !stage.isPlaying else { return }
        guard let idx = session.currentIndex else { setStatus("Session finished. Press R to restart."); return }
        guard let (a, b) = specs() else { return }
        let curve: Curve
        switch slot {
        case .a: curve = a
        case .b: curve = b
        case .x:
            if xPlayed && !xDropped { setStatus("X was already played this trial. Answer 1 (X is A) or 2 (X is B)."); return }
            curve = session.trials[idx].xIsA ? a : b
        }
        stage.play(curve) { [weak self] result in self?.played(slot, result) }
    }

    private func played(_ slot: Slot, _ r: PlayResult) {
        lastRefreshInterval = r.refreshInterval
        let n = (session.currentIndex ?? 0) + 1
        switch slot {
        case .a: setStatus("Played A. Trial \(n) of \(session.trials.count).")
        case .b: setStatus("Played B. Trial \(n) of \(session.trials.count).")
        case .x:
            let drops = r.log.droppedFrameCount(refreshInterval: r.refreshInterval)
            xPlayed = true
            xDropped = drops > 0
            if drops > 0 {
                setStatus("A frame was dropped while playing X (\(drops)). Press X to replay it. Answering now voids this trial.")
            } else {
                setStatus("Trial \(n) of \(session.trials.count): is X the same as A (1) or B (2)?")
            }
        }
    }

    private func answer(xIsA: Bool) {
        guard !stage.isPlaying, let idx = session.currentIndex else { return }
        guard xPlayed else { setStatus("Play X first."); return }
        session.trials[idx].answer = xIsA ? .a : .b
        session.trials[idx].voided = xDropped
        xPlayed = false
        xDropped = false
        if session.isComplete {
            showVerdict()
        } else {
            setStatus("Trial \(idx + 2) of \(session.trials.count). Play A, B and X.")
        }
    }

    private func showVerdict() {
        guard let (a, b) = specs() else { return }
        let v = session.verdict
        let interval = lastRefreshInterval ?? 1.0 / Double(NSScreen.main?.maximumFramesPerSecond ?? 60)
        let gap = GapAnalysis(a: a, b: b, frameInterval: interval, travel: Double(StageView.trackX1 - StageView.trackX0))
        stage.overlay = OverlayInfo(a: a, b: b, specA: fieldA.stringValue, specB: fieldB.stringValue, headline: v.text, gap: gap)
        setStatus("\(v.text)\nPress R to restart.")
    }

    private func restart() {
        guard !stage.isPlaying else { return }
        var rng = SystemRandomNumberGenerator()
        session = Session(using: &rng)
        xPlayed = false
        xDropped = false
        stage.overlay = nil
        stage.resetSquare()
        setStatus("New session. Trial 1 of \(session.trials.count). Play A, B and X.")
    }

    // MARK: verification modes

    private func runOverlay(path: String) {
        var trials = (0..<12).map { Trial(xIsA: $0 % 2 == 0, answer: $0 % 2 == 0 ? .a : .b) }
        trials[5].answer = trials[5].xIsA ? .b : .a
        session = Session(trials: trials)
        showVerdict()
        after(0.5) {
            let view = self.window.contentView!
            guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { print("overlay: no bitmap rep"); exit(2) }
            view.cacheDisplay(in: view.bounds, to: rep)
            guard let png = rep.representation(using: .png, properties: [:]) else { print("overlay: png encode failed"); exit(2) }
            do {
                try png.write(to: URL(fileURLWithPath: path))
                print("overlay: wrote \(path) (\(rep.pixelsWide)x\(rep.pixelsHigh), \(png.count) bytes)")
                exit(0)
            } catch {
                print("overlay: \(error)")
                exit(2)
            }
        }
    }

    private func runSelfTest(path: String) {
        guard let (a, b) = specs() else { exit(2) }
        var sequence: [(String, Curve)] = []
        for round in 0..<3 {
            sequence.append(("A", a))
            sequence.append(("B", b))
            sequence.append(("X", round % 2 == 0 ? b : a))
        }
        var results: [[String: Any]] = []
        var intervals: [Double] = []
        func step(_ i: Int) {
            guard i < sequence.count else {
                stallProbe(a) { probe in
                    self.writeSelfTest(path: path, plays: results, intervals: intervals, stallProbe: probe)
                }
                return
            }
            let (label, curve) = sequence[i]
            stage.play(curve) { r in
                intervals.append(r.refreshInterval)
                let gaps = r.log.gaps
                let t0 = r.log.frames.first?.target ?? 0
                let diff = r.log.frames.map { abs($0.progress - curve.progress(at: $0.target - t0)) }.max() ?? 0
                let text = label == "A" ? self.fieldA.stringValue : label == "B" ? self.fieldB.stringValue
                    : (curve == a ? "A: " + self.fieldA.stringValue : "B: " + self.fieldB.stringValue)
                results.append([
                    "play": i + 1,
                    "label": label,
                    "curveText": text,
                    "frameCount": r.log.frames.count,
                    "droppedFrames": r.log.droppedFrameCount(refreshInterval: r.refreshInterval),
                    "maxGapMs": (gaps.max() ?? 0) * 1000,
                    "meanGapMs": gaps.isEmpty ? 0 : gaps.reduce(0, +) / Double(gaps.count) * 1000,
                    "playRefreshIntervalMs": r.refreshInterval * 1000,
                    "maxAbsProgressDiff": diff,
                ])
                self.after(0.3) { step(i + 1) }
            }
        }
        step(0)
    }

    // Blocks the main thread mid-play to prove the dropped-frame detector fires end to end.
    private func stallProbe(_ curve: Curve, _ done: @escaping ([String: Any]) -> Void) {
        after(0.3) {
            self.after(0.1) { Thread.sleep(forTimeInterval: 0.040) }
            self.stage.play(curve) { r in
                let gaps = r.log.gaps
                done([
                    "stallMs": 40,
                    "frameCount": r.log.frames.count,
                    "droppedFrames": r.log.droppedFrameCount(refreshInterval: r.refreshInterval),
                    "maxGapMs": (gaps.max() ?? 0) * 1000,
                ])
            }
        }
    }

    private func writeSelfTest(path: String, plays: [[String: Any]], intervals: [Double] = [], stallProbe: [String: Any]? = nil, note: String? = nil) {
        let screen = NSScreen.main
        var root: [String: Any] = [
            "refreshIntervalMs": median(intervals) * 1000,
            "screenNominalHz": screen?.maximumFramesPerSecond ?? 0,
            "screenName": screen?.localizedName ?? "unknown",
            "backingScale": screen?.backingScaleFactor ?? 0,
            "plays": plays,
        ]
        if let stallProbe { root["stallProbe"] = stallProbe }
        if let note { root["note"] = note }
        do {
            let data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: URL(fileURLWithPath: path))
            print("selftest: wrote \(path) (\(plays.count) plays)")
            exit(note == nil ? 0 : 2)
        } catch {
            print("selftest: \(error)")
            exit(2)
        }
    }
}

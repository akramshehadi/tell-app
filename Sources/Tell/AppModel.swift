import AppKit
import Observation
import TellCore

enum Screen: Equatable {
    case bench, tell, limit
    case tellResult(LogEntry), limitResult(LogEntry)
    case logbook

    var isResult: Bool {
        switch self {
        case .tellResult, .limitResult: return true
        default: return false
        }
    }

    var isTest: Bool {
        switch self {
        case .tell, .limit: return true
        default: return false
        }
    }
}

@MainActor @Observable
final class AppModel {
    static let saveFailedBanner = "Could not save this result."
    static let lateFrameNotice = "A frame arrived late. That play does not count."
    static let corruptBanner = "The logbook could not be read. It was kept as logbook.corrupt-….json and a new one was started."
    static let newerBanner = "This logbook was written by a newer version of Tell. It can be read here but not changed."

    var screen: Screen = .bench
    var draft: BenchDraft
    private(set) var tell: TellSession?
    private(set) var limit: LimitSession?
    private(set) var lastEntry: LogEntry?
    private(set) var logbook: Logbook
    private(set) var settings: AppSettings
    let stage = StageController()
    /// The stimulus on stage now. In Limit, `.a` and `.b` are the first and second interval.
    private(set) var playing: Stimulus?
    /// Stimuli whose play finished cleanly in the current round.
    private(set) var played: Set<Stimulus> = []
    var notice: String?
    var banner: String?
    /// Bumped to restart the reveal.
    private(set) var revealToken = 0
    /// Bumped when the person asks to skip the reveal.
    private(set) var revealSkipRequested = 0
    /// Set by the reveal while it is animating, so keys skip it then and are left alone otherwise.
    @ObservationIgnored var revealRunning = false
    /// The inline "End this test?" question is showing in place of the answer row.
    private(set) var confirmingEnd = false
    /// Counts answers refused for want of a play, so the line saying why can flash.
    private(set) var refusedAnswers = 0
    var selectedEntryID: UUID?
    /// True when settings did not exist yet, so the Bench shows its one-sentence explanation.
    let isFirstLaunch: Bool

    @ObservationIgnored let sound = SoundPlayer()
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var playToken = 0
    @ObservationIgnored private var answerClockStart: TimeInterval?
    @ObservationIgnored private var setup = Setup()
    @ObservationIgnored private var keyMonitor: Any?

    /// What the running session was started from, kept so the logbook entry matches what was played.
    private struct Setup {
        var aText = ""
        var bText = ""
        var stimulus = StimulusKind.slide
    }

    init() {
        let store = SettingsStore()
        settingsStore = store
        var settings = store.load()
        let firstLaunch = !settings.hasLaunchedBefore
        isFirstLaunch = firstLaunch
        settings.hasLaunchedBefore = true
        self.settings = settings
        if firstLaunch { try? store.save(settings) }
        logbook = Logbook.load(from: AppPaths.logbookURL)
        draft = BenchDraft(rounds: settings.rounds)
        if firstLaunch, let first = Examples.all.first {
            draft.aText = first.aText
            draft.bText = first.bText
        }
        if logbook.recoveredFromCorruption {
            banner = Self.corruptBanner
        } else if logbook.isFromNewerVersion {
            banner = Self.newerBanner
        }
        sound.isEnabled = settings.soundsOn
        installKeyMonitor()
    }

    // MARK: Navigation

    /// Bench and Logbook only, and never while a test is running.
    func canShow(_ target: Screen) -> Bool {
        guard !screen.isTest else { return false }
        return target == .bench || target == .logbook
    }

    func show(_ target: Screen) {
        guard canShow(target) else { return }
        screen = target
    }

    var canNewTest: Bool {
        switch screen {
        case .tellResult, .limitResult, .logbook: return true
        default: return false
        }
    }

    func newTest() {
        guard canNewTest else { return }
        screen = .bench
    }

    func canLoadExample(_ example: Example) -> Bool { !screen.isTest }

    func loadExample(_ example: Example) {
        guard canLoadExample(example) else { return }
        draft.aText = example.aText
        draft.bText = example.bText
        screen = .bench
    }

    func canOpen(entry: LogEntry) -> Bool { !screen.isTest && logbook.entries.contains { $0.id == entry.id } }

    /// Shows the entry's plate or staircase again, in the Logbook.
    func open(entry: LogEntry) {
        guard canOpen(entry: entry) else { return }
        selectedEntryID = entry.id
        screen = .logbook
        revealToken += 1
    }

    /// The entry the result actions work on: the one on the result screen, or the selected Logbook row.
    var currentEntry: LogEntry? {
        switch screen {
        case let .tellResult(entry), let .limitResult(entry): return entry
        case .logbook: return logbook.entries.first { $0.id == selectedEntryID }
        default: return nil
        }
    }

    // MARK: Starting a test

    var canBegin: Bool { screen == .bench && draft.readiness == .ready }

    func begin() {
        guard canBegin else { return }
        start(draft: draft, rounds: draft.rounds)
    }

    private func start(draft: BenchDraft, rounds: Int) {
        guard case let .success(a) = draft.a else { return }
        stage.cancel()
        resetRound()
        notice = nil
        setup = Setup(aText: draft.aText, bText: draft.bText, stimulus: draft.stimulus)
        stage.stimulus = draft.stimulus
        switch draft.mode {
        case .tell:
            guard case let .success(b) = draft.b else { return }
            tell = TellSession(a: a.spec, b: b.spec, rounds: rounds, using: &rng)
            limit = nil
            screen = .tell
        case .limit:
            guard let session = try? LimitSession(reference: a.spec, dimension: draft.limitDimension, using: &rng) else { return }
            limit = session
            tell = nil
            screen = .limit
        }
    }

    private func resetRound() {
        confirmingEnd = false
        played = []
        answerClockStart = nil
        playing = nil
    }

    // MARK: Playing

    func canPlay(_ stimulus: Stimulus) -> Bool {
        switch screen {
        case .tell: return tell.map { !$0.isFinished } ?? false
        case .limit: return stimulus != .x && (limit?.current != nil)
        default: return false
        }
    }

    func play(_ stimulus: Stimulus) {
        guard canPlay(stimulus), let spec = spec(for: stimulus) else { return }
        notice = nil
        playToken += 1
        let token = playToken
        playing = stimulus
        stage.stimulus = setup.stimulus
        stage.accessibilityLabel = "Motion stage, playing \(stimulus.rawValue.uppercased())"
        stage.play(spec) { [weak self] outcome in
            self?.finishPlay(stimulus, token: token, outcome: outcome)
        }
    }

    private func spec(for stimulus: Stimulus) -> MotionSpec? {
        if let tell, screen == .tell { return tell.spec(for: stimulus) }
        guard let limit, let trial = limit.current else { return nil }
        let specs = limit.specs(for: trial)
        switch stimulus {
        case .a: return specs.first
        case .b: return specs.second
        case .x: return nil
        }
    }

    private func finishPlay(_ stimulus: Stimulus, token: Int, outcome: PlayOutcome) {
        guard token == playToken else { return }
        playing = nil
        stage.accessibilityLabel = "Motion stage"
        guard case let .finished(clean, _, _) = outcome else { return }
        if !clean, settings.discardLatePlays {
            notice = Self.lateFrameNotice
            return
        }
        played.insert(stimulus)
        tell?.recordPlay(stimulus)
        if answerClockStart == nil { answerClockStart = ProcessInfo.processInfo.systemUptime }
    }

    // MARK: Answering

    var canAnswer: Bool { answerBlockedReason == nil && screen.isTest && (tell != nil || limit != nil) }

    /// Why an answer would be refused right now, or nil when it would be accepted (or there is nothing to answer).
    var answerBlockedReason: String? {
        switch screen {
        case .tell:
            guard let tell, !tell.isFinished else { return nil }
            return played.contains(.x) ? nil : "Play X first"
        case .limit:
            guard limit?.current != nil else { return nil }
            switch (played.contains(.a), played.contains(.b)) {
            case (true, true): return nil
            case (false, false): return "Play A and B first"
            case (false, true): return "Play A first"
            case (true, false): return "Play B first"
            }
        default:
            return nil
        }
    }

    /// `first` means A, or the left choice: "X is A" in Tell, "the first was quicker" or "the first was bouncier" in Limit.
    func answer(first: Bool) {
        guard canAnswer else {
            if screen.isTest, answerBlockedReason != nil { refusedAnswers += 1 }
            return
        }
        stage.cancel()
        let seconds = answerClockStart.map { ProcessInfo.processInfo.systemUptime - $0 } ?? 0
        if var session = tell {
            guard (try? session.answer(xIsA: first, after: seconds)) != nil else { return }
            tell = session
            nextRound()
            if session.isFinished { finishTell(session) }
        } else if var session = limit {
            session.answer(
                firstWasMore: LimitAnswer.firstWasMore(pickedFirst: first, dimension: session.dimension), using: &rng)
            limit = session
            nextRound()
            if session.isFinished { finishLimit(session) }
        }
    }

    private func nextRound() {
        resetRound()
        notice = nil
        sound.tick()
    }

    var canUndoAnswer: Bool { screen == .tell && (tell?.currentIndex ?? 0) > 0 }

    func undoAnswer() {
        guard canUndoAnswer, var session = tell else { return }
        stage.cancel()
        guard session.undoLastAnswer() else { return }
        tell = session
        resetRound()
        notice = nil
    }

    var canEndTest: Bool { screen.isTest }

    /// Asks "End this test?" inline. The play on stage is left to finish.
    func askToEnd() {
        guard canEndTest else { return }
        confirmingEnd = true
    }

    func keepGoing() { confirmingEnd = false }

    /// The view asks for confirmation before calling this. Nothing is kept.
    func endTest() {
        guard canEndTest else { return }
        stage.cancel()
        resetRound()
        tell = nil
        limit = nil
        notice = nil
        screen = .bench
    }

    // MARK: Finishing

    private func finishTell(_ session: TellSession) {
        guard let result = session.result else { return }
        let entry = LogEntry(
            kind: .tell(a: session.a, b: session.b, aText: setup.aText, bText: setup.bText, result: result),
            stimulus: setup.stimulus.rawValue, refreshRate: stage.refreshRate ?? 0)
        tell = nil
        conclude(entry, screen: .tellResult(entry))
    }

    private func finishLimit(_ session: LimitSession) {
        guard let result = session.result else { return }
        let entry = LogEntry(
            kind: .limit(reference: session.reference, referenceText: setup.aText, result: result),
            stimulus: setup.stimulus.rawValue, refreshRate: stage.refreshRate ?? 0)
        limit = nil
        conclude(entry, screen: .limitResult(entry))
    }

    private func conclude(_ entry: LogEntry, screen result: Screen) {
        logbook.add(entry)
        persistLogbook()
        lastEntry = entry
        selectedEntryID = entry.id
        screen = result
        revealToken += 1
    }

    private func persistLogbook() {
        do {
            try logbook.save(to: AppPaths.logbookURL)
            if banner == Self.saveFailedBanner { banner = nil }
        } catch {
            banner = Self.saveFailedBanner
        }
    }

    var canRetrySave: Bool { banner == Self.saveFailedBanner }

    func retrySave() {
        guard canRetrySave else { return }
        persistLogbook()
    }

    // MARK: Result actions

    var resultText: String? {
        guard let entry = currentEntry else { return nil }
        switch entry.kind {
        case let .tell(_, _, aText, bText, result):
            return ResultText.tell(result, a: aText, b: bText)
        case let .limit(reference, referenceText, result):
            return ResultText.limit(result, reference: reference, referenceText: referenceText, refreshRate: entry.refreshRate)
        }
    }

    var canCopyResult: Bool { resultText != nil }

    func copyResult() {
        guard let text = resultText else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    var canReplayReveal: Bool { currentEntry != nil }

    func replayReveal() {
        guard canReplayReveal else { return }
        revealToken += 1
    }

    var canRunAgain: Bool { currentEntry != nil }

    /// Same specs, same test, fresh session.
    func runAgain() { rerun(rounds: nil) }

    var canRun24: Bool {
        guard let entry = currentEntry, case let .tell(_, _, _, _, result) = entry.kind else { return false }
        return result.verdict == .tooClose && result.rounds != 24
    }

    func run24() {
        guard canRun24 else { return }
        rerun(rounds: 24)
    }

    private func rerun(rounds: Int?) {
        guard let entry = currentEntry, !screen.isTest else { return }
        var restored = draft(from: entry)
        if let rounds { restored.rounds = rounds }
        guard restored.readiness == .ready else {
            draft = restored
            screen = .bench
            return
        }
        start(draft: restored, rounds: restored.rounds)
    }

    private func draft(from entry: LogEntry) -> BenchDraft {
        var restored = draft
        restored.stimulus = StimulusKind(rawValue: entry.stimulus) ?? .slide
        switch entry.kind {
        case let .tell(_, _, aText, bText, result):
            restored.mode = .tell
            restored.aText = aText
            restored.bText = bText
            restored.rounds = result.rounds
        case let .limit(_, referenceText, result):
            restored.mode = .limit
            restored.aText = referenceText
            restored.limitDimension = result.dimension
        }
        return restored
    }

    /// B moved halfway toward A. Only when both are the same kind of motion and not already together.
    private var harderText: String? {
        guard let entry = currentEntry, case let .tell(_, _, aText, bText, _) = entry.kind,
              case let .success(a) = SpecParser.parse(aText), case let .success(b) = SpecParser.parse(bText) else { return nil }
        return Harder.halfway(a: a, b: b)
    }

    var canMakeHarder: Bool { !screen.isTest && harderText != nil }

    func makeHarder() {
        guard canMakeHarder, let text = harderText, let entry = currentEntry else { return }
        var restored = draft(from: entry)
        restored.bText = text
        draft = restored
        screen = .bench
    }

    // MARK: Logbook

    func canDelete(entryID: UUID) -> Bool { screen == .logbook && logbook.entries.contains { $0.id == entryID } }

    func delete(entryID: UUID, undoManager: UndoManager?) {
        guard canDelete(entryID: entryID), let removed = logbook.remove(id: entryID) else { return }
        if selectedEntryID == entryID { selectedEntryID = nil }
        persistLogbook()
        undoManager?.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.restore(removed, undoManager: undoManager) }
        }
        undoManager?.setActionName("Delete Entry")
    }

    /// Undo of a delete. Registering the delete again inside it is what makes redo work.
    private func restore(_ entry: LogEntry, undoManager: UndoManager?) {
        logbook.insert(entry)
        persistLogbook()
        undoManager?.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.delete(entryID: entry.id, undoManager: undoManager) }
        }
        undoManager?.setActionName("Delete Entry")
    }

    // MARK: Settings

    /// Applies, saves and propagates a settings change. A failed save is not worth interrupting anyone for:
    /// the setting still holds for this run.
    func updateSettings(_ change: (inout AppSettings) -> Void) {
        let before = settings
        change(&settings)
        if !([12, 24].contains(settings.rounds)) { settings.rounds = before.rounds }
        if settings.rounds != before.rounds { draft.rounds = settings.rounds }
        sound.isEnabled = settings.soundsOn
        try? settingsStore.save(settings)
    }

    /// The stage follows the Bench's stimulus choice so its travel is known before a test begins.
    func syncStage() { stage.stimulus = draft.stimulus }

    // MARK: Keys

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
        }
    }

    /// True when the event was used. Text editing, sheets and menu shortcuts are left alone.
    private func handle(_ event: NSEvent) -> Bool {
        let window = NSApp.keyWindow
        guard window?.attachedSheet == nil, NSApp.modalWindow == nil else { return false }
        let typing = window?.firstResponder is NSTextView
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if modifiers == .command, !typing { return handleCommand(event) }
        guard !typing, modifiers.isEmpty else { return false }
        if screen.isTest { return handleTestKey(event) }
        guard revealRunning, screen.isResult else { return false }
        revealSkipRequested += 1
        return true
    }

    private func handleCommand(_ event: NSEvent) -> Bool {
        switch event.keyCode {
        case 47 where screen.isTest:
            askToEnd()
        case 6 where screen == .tell:
            undoAnswer()
        case 15 where currentEntry != nil && !screen.isTest:
            replayReveal()
        default:
            return false
        }
        return true
    }

    private func handleTestKey(_ event: NSEvent) -> Bool {
        let key = event.charactersIgnoringModifiers?.lowercased()
        if confirmingEnd {
            switch (event.keyCode, key) {
            case (53, _), (36, _), (76, _): keepGoing()
            case (_, "e"?): endTest()
            default: break
            }
            return true
        }
        switch (event.keyCode, key) {
        case (53, _): askToEnd()
        case (123, _): if !event.isARepeat { answer(first: true) }
        case (124, _): if !event.isARepeat { answer(first: false) }
        case (_, "a"?): if !event.isARepeat { play(.a) }
        case (_, "b"?): if !event.isARepeat { play(.b) }
        case (_, " "?) where screen == .tell: if !event.isARepeat { play(.x) }
        default: return false
        }
        return true
    }

    /// Snapshot rendering only: puts the model in a fixed state without playing anything.
    func pose(
        screen: Screen, tell: TellSession? = nil, limit: LimitSession? = nil, playing: Stimulus? = nil, played: Set<Stimulus> = [],
        logbook: Logbook? = nil
    ) {
        if let logbook { self.logbook = logbook }
        self.tell = tell
        self.limit = limit
        self.playing = playing
        self.played = played
        if case let .tellResult(entry) = screen { selectedEntryID = entry.id }
        self.screen = screen
    }
}

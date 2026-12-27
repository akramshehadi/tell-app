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

    var screen: Screen = .bench {
        didSet { if screen != oldValue, screen != .logbook { openedEntry = nil } }
    }
    var draft: BenchDraft
    private(set) var tell: TellSession?
    private(set) var limit: LimitSession?
    private(set) var lastEntry: LogEntry?
    var logbook: Logbook
    private(set) var settings: AppSettings
    let stage = StageController()
    /// The stimulus on stage now. In Limit, `.a` and `.b` are the first and second interval.
    private(set) var playing: Stimulus?
    /// Stimuli whose play finished cleanly in the current round.
    private(set) var played: Set<Stimulus> = []
    var notice: String?
    var banner: String?
    /// The result on screen is in the logbook on disk. False while a save has failed, so the header never claims it.
    private(set) var resultKept = false
    /// Bumped to restart the reveal.
    var revealToken = 0
    /// Bumped when the person asks to skip the reveal.
    var revealSkipRequested = 0
    /// Set by the reveal while it is animating, so keys skip it then and are left alone otherwise.
    @ObservationIgnored var revealRunning = false
    /// False while an opened Logbook entry shows its plate finished at once; a result, and Replay Reveal, run it.
    @ObservationIgnored var revealAnimates = true
    /// The inline "End this test?" question is showing in place of the answer row.
    private(set) var confirmingEnd = false
    /// Counts answers refused for want of a play, so the line saying why can flash.
    private(set) var refusedAnswers = 0
    var selectedEntryID: UUID?
    /// The Logbook entry shown as its result screen, or nil while the list shows.
    var openedEntry: LogEntry?
    /// `PlateGeometry.reach` of the running test's motions: the stage shortens its travel to keep an overshoot on screen.
    private(set) var stageReach = 1.0 { didSet { stage.reach = stageReach } }
    /// Bumped when any undo manager changes, so the Undo and Redo menu items refresh.
    var undoRevision = 0
    /// The window the model's keys and sheets belong to.
    @ObservationIgnored weak var mainWindow: NSWindow?
    /// True when nothing of the user's was saved, so the Bench shows its one-sentence explanation above the example.
    let openedOnExample: Bool

    @ObservationIgnored let sound = SoundPlayer()
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var playToken = 0
    @ObservationIgnored private var answerClockStart: TimeInterval?
    @ObservationIgnored private var setup = Setup()
    @ObservationIgnored var keyMonitor: Any?
    @ObservationIgnored var cardPanelOpen = false
    /// Snapshots render without a window, so they count as having one for what a window enables.
    @ObservationIgnored private(set) var isPosed = false
    @ObservationIgnored private var draftSave: Task<Void, Never>?

    /// What the running session was started from, kept so the logbook entry matches what was played.
    private struct Setup {
        var aText = ""
        var bText = ""
        var stimulus = StimulusKind.slide
        /// The stage travel when the first play of the test began.
        var travel: Double?
    }

    init() {
        let store = SettingsStore()
        settingsStore = store
        var settings = store.load()
        let firstLaunch = !settings.hasLaunchedBefore
        openedOnExample = settings.draft?.isBlank ?? true
        settings.hasLaunchedBefore = true
        self.settings = settings
        logbook = Logbook.load(from: AppPaths.logbookURL)
        let restored = BenchDraft.opening(saved: settings.draft, rounds: settings.rounds)
        draft = restored
        self.settings.draft = restored
        if firstLaunch { try? store.save(self.settings) }
        if logbook.recoveredFromCorruption {
            banner = Self.corruptBanner
        } else if logbook.isFromNewerVersion {
            banner = Self.newerBanner
        }
        sound.isEnabled = settings.soundsOn
        installKeyMonitor()
        FocusVisibility.shared.install()
        observeUndoManagers()
    }

    // MARK: Navigation

    /// Bench and Logbook only, and never while a test is running.
    func canShow(_ target: Screen) -> Bool {
        guard !screen.isTest else { return false }
        return target == .bench || target == .logbook
    }

    func show(_ target: Screen) {
        guard canShow(target) else { return }
        if target == .logbook, screen == .logbook {
            closeEntry()
            return
        }
        if target == .logbook, selectedEntry == nil { selectedEntryID = logbook.entries.first?.id }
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

    /// The entry the result actions work on: the one on the result screen, or the selected Logbook row.
    var currentEntry: LogEntry? {
        switch screen {
        case let .tellResult(entry), let .limitResult(entry): return entry
        case .logbook: return openedEntry ?? selectedEntry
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
            stageReach = PlateGeometry.reach(a: a.spec, b: b.spec)
            limit = nil
            screen = .tell
        case .limit:
            guard let session = try? LimitSession(reference: a.spec, dimension: draft.limitDimension, using: &rng) else { return }
            limit = session
            stageReach = session.reach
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
        if setup.travel == nil, stage.travelPoints > 0 { setup.travel = stage.travelPoints }
        stage.accessibilityState = "Playing \(stimulus.rawValue.uppercased())"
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

    static func cutShortNotice(_ stimulus: Stimulus) -> String {
        "\(stimulus.rawValue.uppercased()) was cut short. Play it again."
    }

    private func finishPlay(_ stimulus: Stimulus, token: Int, outcome: PlayOutcome) {
        // A play replaced by another reports after the new one has taken the token, so it is judged before the guard.
        if case let .cut(settled, clean) = outcome {
            guard screen.isTest else { return }
            if settled {
                register(stimulus, clean: clean)
            } else if playing != stimulus {
                notice = Self.cutShortNotice(stimulus)
            }
            return
        }
        guard token == playToken else { return }
        playing = nil
        stage.accessibilityState = "Idle"
        guard case let .finished(clean, _, _) = outcome else { return }
        if notice == Self.cutShortNotice(stimulus) { notice = nil }
        register(stimulus, clean: clean)
    }

    /// A play counts as seen once its motion has settled, unless a frame came late.
    private func register(_ stimulus: Stimulus, clean: Bool) {
        if !clean, settings.discardLatePlays {
            notice = Self.lateFrameNotice
            return
        }
        played.insert(stimulus)
        announce("Played \(stimulus.rawValue.uppercased())")
        tell?.recordPlay(stimulus)
        if answerClockStart == nil { answerClockStart = ProcessInfo.processInfo.systemUptime }
    }

    // MARK: Answering

    var canAnswer: Bool { answerBlockedReason == nil && screen.isTest && (tell != nil || limit != nil) }

    /// Why an answer would be refused right now, or nil when it would be accepted (or there is nothing to answer).
    /// A motion counts as seen once it has settled, so one still playing is waited for rather than played again.
    var answerBlockedReason: String? {
        func waiting(_ needed: [Stimulus]) -> String? {
            guard let playing, needed.contains(playing) else { return nil }
            return "Wait for \(playing.rawValue.uppercased()) to finish."
        }
        switch screen {
        case .tell:
            guard let tell, !tell.isFinished else { return nil }
            return played.contains(.x) ? nil : (waiting([.x]) ?? "Play X first.")
        case .limit:
            guard limit?.current != nil else { return nil }
            let missing = [Stimulus.a, .b].filter { !played.contains($0) }
            if let wait = waiting(missing) { return wait }
            switch (played.contains(.a), played.contains(.b)) {
            case (true, true): return nil
            case (false, false): return "Play both first."
            case (false, true): return "Play A first."
            case (true, false): return "Play B first."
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
        if let tell, !tell.isFinished {
            announce("Round \(tell.currentIndex + 1) of \(tell.rounds)")
        } else if let limit, !limit.isFinished {
            announce("Round \(limit.trials.count)")
        }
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

    /// How far the edge travelled on the stage this test was played on, so a gap in points can always be read
    /// against the same travel, whatever size the window is later.
    private var travelUsed: Double? {
        let travel = setup.travel ?? stage.travelPoints
        return travel > 0 ? travel.rounded() : nil
    }

    private func finishTell(_ session: TellSession) {
        guard let result = session.result else { return }
        let entry = LogEntry(
            kind: .tell(a: session.a, b: session.b, aText: setup.aText, bText: setup.bText, result: result),
            stimulus: setup.stimulus.rawValue, refreshRate: stage.refreshRate ?? 0, travelPoints: travelUsed)
        tell = nil
        conclude(entry, screen: .tellResult(entry))
    }

    private func finishLimit(_ session: LimitSession) {
        guard let result = session.result else { return }
        let entry = LogEntry(
            kind: .limit(reference: session.reference, referenceText: setup.aText, result: result),
            stimulus: setup.stimulus.rawValue, refreshRate: stage.refreshRate ?? 0, travelPoints: travelUsed)
        limit = nil
        conclude(entry, screen: .limitResult(entry))
    }

    private func conclude(_ entry: LogEntry, screen result: Screen) {
        logbook.add(entry)
        resultKept = persistLogbook()
        lastEntry = entry
        selectedEntryID = entry.id
        screen = result
        revealAnimates = true
        revealToken += 1
    }

    @discardableResult
    func persistLogbook() -> Bool {
        do {
            try logbook.save(to: AppPaths.logbookURL)
            if banner == Self.saveFailedBanner { banner = nil }
            return true
        } catch {
            banner = Self.saveFailedBanner
            return false
        }
    }

    var canRetrySave: Bool { banner == Self.saveFailedBanner }

    func retrySave() {
        guard canRetrySave else { return }
        if persistLogbook() && screen.isResult { resultKept = true }
    }

    // MARK: Result actions

    var resultText: String? {
        guard let entry = currentEntry else { return nil }
        switch entry.kind {
        case let .tell(_, _, aText, bText, result):
            return ResultText.tell(result, a: aText, b: bText, travel: entry.travel, refreshRate: entry.refreshRate)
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

    /// A result, or an entry opened from the Logbook: both show the plate or staircase.
    var canReplayReveal: Bool { screen.isResult || canCloseEntry }

    func replayReveal() {
        guard canReplayReveal else { return }
        revealAnimates = true
        revealToken += 1
    }

    var canRunAgain: Bool { currentEntry != nil }

    /// Same specs, same test, fresh session.
    func runAgain() { rerun(rounds: nil) }

    var canRun24: Bool {
        guard !screen.isTest, let entry = currentEntry, case let .tell(_, _, _, _, result) = entry.kind else { return false }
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
        draft = restored
        guard restored.readiness == .ready else {
            screen = .bench
            return
        }
        start(draft: restored, rounds: restored.rounds)
    }

    func draft(from entry: LogEntry) -> BenchDraft {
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
        guard let entry = currentEntry, case let .tell(_, _, aText, bText, result) = entry.kind, result.verdict == .canTell,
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

    // MARK: Settings

    /// Applies, saves and propagates a settings change. A failed save is not worth interrupting anyone for:
    /// the setting still holds for this run.
    func updateSettings(_ change: (inout AppSettings) -> Void) {
        let before = settings
        change(&settings)
        settings.draft = draft
        if !([12, 24].contains(settings.rounds)) { settings.rounds = before.rounds }
        if settings.rounds != before.rounds { draft.rounds = settings.rounds }
        sound.isEnabled = settings.soundsOn
        try? settingsStore.save(settings)
    }

    /// Writes the Bench as it stands a moment after the last edit, so typing does not write a file per key.
    func scheduleDraftSave() {
        draftSave?.cancel()
        draftSave = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled, let self else { return }
            self.updateSettings { _ in }
        }
    }

    /// The stage follows the Bench's stimulus choice so its travel is known before a test begins.
    func syncStage() { stage.stimulus = draft.stimulus }

    /// Snapshot rendering only: puts the model in a fixed state without playing anything.
    func pose(
        screen: Screen, tell: TellSession? = nil, limit: LimitSession? = nil, playing: Stimulus? = nil, played: Set<Stimulus> = [],
        logbook: Logbook? = nil, selected: UUID? = nil, opened: LogEntry? = nil
    ) {
        isPosed = true
        resultKept = screen.isResult
        if let logbook { self.logbook = logbook }
        if let selected { selectedEntryID = selected }
        self.screen = screen
        revealAnimates = screen != .logbook
        openedEntry = opened
        self.tell = tell
        self.limit = limit
        if let tell { stageReach = PlateGeometry.reach(a: tell.a, b: tell.b) }
        if let limit { stageReach = limit.reach }
        self.playing = playing
        self.played = played
        switch screen {
        case let .tellResult(entry), let .limitResult(entry): selectedEntryID = entry.id
        case .logbook: selectedEntryID = selectedEntryID ?? self.logbook.entries.first?.id
        default: break
        }
    }
}

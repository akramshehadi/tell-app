import SwiftUI
import TellCore

/// The result of a blind test: the verdict, the figures, the exposure plate, the specs, the rounds and the
/// actions. One clock (`phase`) drives all of it, so a key press skips to the end, Cmd-R starts over and a
/// snapshot can freeze it anywhere.
struct RevealView: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @Environment(\.forcedFocus) private var forced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let model: AppModel
    let entry: LogEntry
    let a: MotionSpec, b: MotionSpec
    let aText: String, bText: String
    let result: TellResult
    /// Snapshots hold the reveal at one moment instead of running it.
    var frozenPhase: Double?

    @State private var start = Date()
    @State private var finished = false
    @State private var soundPlayed = false
    @State private var copied = false
    @State private var cache = PlateCache()
    @FocusState private var focus: String?

    var body: some View {
        let axis = PlateAxis(page: page, reach: cache.reach(id: entry.id, a: a, b: b))
        let plate = cache.plate(id: entry.id, a: a, b: b, travel: axis.travel)
        let clock = RevealClock(window: plate.window, rounds: result.rounds)
        let headline = Headline(verdict: result.verdict, width: page.grid.content, rounds: result.rounds)
        let layout = RevealLayout(
            page: page, headlineFit: headline.fittingSize, hasNote: headline.note != nil,
            legendLines: RevealLayout.legendLines(page: page, aText: aText, bText: bText))
        TimelineView(.animation(paused: finished || frozenPhase != nil)) { context in
            let phase = frozenPhase ?? (finished ? .infinity : context.date.timeIntervalSince(start))
            reveal(phase: phase, clock: clock, layout: layout, plate: plate, axis: axis, headline: headline)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onChange(of: model.revealSkipRequested) { finish() }
        .task(id: model.revealToken) { await run(clock) }
        .onDisappear { model.revealRunning = false }
    }

    // MARK: Composition

    private func reveal(
        phase: Double, clock: RevealClock, layout: RevealLayout, plate: PlateGeometry, axis: PlateAxis, headline: Headline
    ) -> some View {
        Surface {
            RevealContent(
                a: a, b: b, aText: aText, bText: bText, result: result, travel: entry.travel, plate: plate, axis: axis, layout: layout, clock: clock,
                headline: headline, phase: phase)
            ActionRow(
                items: actions, y: layout.actionsY, height: layout.actionsHeight, live: phase >= clock.specsAt,
                focus: $focus)
        }
    }

    // MARK: Actions

    private var actions: [ActionItem] {
        var items = [
            ActionItem(
                id: "copy", title: copied ? "Copied" : "Copy result", keys: "\u{21E7}\u{2318}C",
                hint: "Copies the result as plain text.",
                action: copy),
            ActionItem(
                id: "save", title: "Save card", keys: "\u{2318}S", enabled: model.canSaveCard,
                hint: "Saves the result as a picture.", action: model.saveCard),
            ActionItem(
                id: "again", title: "Run again", keys: "\u{21E7}\u{2318}R",
                hint: "Runs the same test again.",
                action: model.runAgain),
        ]
        switch result.verdict {
        case .canTell:
            let possible = model.canMakeHarder
            items.append(ActionItem(
                id: "harder", title: "Make it harder", keys: "\u{2318}D", enabled: possible,
                reason: possible ? nil : "These are already as close as Tell can make them.",
                hint: "Moves B halfway toward A on the Bench.", caption: "moves B halfway to A", action: model.makeHarder))
        case .tooClose:
            items.append(ActionItem(
                id: "run24", title: "Run 24 rounds", keys: "\u{2318}D",
                enabled: model.canRun24, hint: "Runs the same test again with 24 rounds for a firmer answer.",
                action: model.run24))
        case .guessing:
            items.append(ActionItem(
                id: "new", title: "New test", keys: "\u{2318}N",
                hint: "Goes back to the Bench.", action: model.newTest))
        }
        return items
    }

    private func copy() {
        model.copyResult()
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            copied = false
        }
    }

    // MARK: Clock

    private func run(_ clock: RevealClock) async {
        start = Date()
        finished = false
        soundPlayed = false
        guard !reduceMotion, model.revealAnimates else {
            finish()
            return
        }
        model.revealRunning = true
        try? await Task.sleep(for: .seconds(clock.verdictAt))
        guard !Task.isCancelled else { return }
        playVerdictSound()
        try? await Task.sleep(for: .seconds(clock.end - clock.verdictAt))
        guard !Task.isCancelled else { return }
        finish()
    }

    /// Skips to the end. The verdict sound is not lost by skipping before it was due.
    private func finish() {
        guard !finished else { return }
        finished = true
        model.revealRunning = false
        playVerdictSound()
    }

    private func playVerdictSound() {
        guard !soundPlayed, model.revealAnimates, frozenPhase == nil else { return }
        soundPlayed = true
        model.sound.verdict()
    }
}

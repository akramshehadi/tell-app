import SwiftUI
import TellCore

/// The result of a Tell test: the verdict, the figures, the exposure plate, the specs, the rounds and the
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
        let axis = PlateAxis(page: page)
        let plate = cache.plate(id: entry.id, a: a, b: b, travel: axis.travel)
        let clock = RevealClock(window: plate.window, rounds: result.rounds)
        let headline = Headline(verdict: result.verdict, width: page.grid.content)
        let layout = RevealLayout(page: page, headlineFit: headline.fittingSize)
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
        let grid = page.grid
        let verdict = ease(phase, clock.verdictAt, clock.verdictAt + RevealClock.verdictFade)
        return Surface {
            headline.view(theme: theme, layout: layout, x: grid.x(1)).opacity(verdict)
            FigureTable(figures: figures(plate), y: layout.tableY, height: layout.tableHeight).opacity(verdict)
            RevealPlate(a: a, b: b, plate: plate, axis: axis, layout: layout, clock: clock, phase: phase)
            specsLine(layout).opacity(ease(phase, clock.specsAt, clock.specsAt + 0.12))
            roundsBlock(layout, clock: clock, phase: phase)
            ActionRow(
                items: actions, y: layout.actionsY, height: layout.actionsHeight, live: phase >= clock.specsAt,
                focus: $focus)
        }
    }

    private func figures(_ plate: PlateGeometry) -> [Figure] {
        let travel = Double(PlateAxis(page: page).travel)
        let points = result.gap.maxDifference * travel
        return [
            Figure(label: "Rounds", value: "\(result.rounds)", column: 1, span: 2),
            Figure(label: "Correct", value: "\(result.correct)", column: 3, span: 2),
            Figure(label: "P-value", value: Stats.formatP(result.pValue), column: 5, span: 2),
            Figure(label: "Largest gap", value: points < 1 ? "<1" : "\(Int(points.rounded()))", unit: " pt", column: 7, span: 3),
            Figure(label: "At", value: "\(Int((result.gap.time * 1000).rounded()))", unit: " ms", column: 10, span: 3),
        ]
    }

    private func specsLine(_ layout: RevealLayout) -> some View {
        let grid = page.grid
        let width = grid.w(6) - 20
        let font = nsMono(12, .medium)
        return ZStack(alignment: .topLeading) {
            ForEach(0..<2, id: \.self) { index in
                let x = grid.x(index == 0 ? 1 : 7)
                let text = middleTruncated(index == 0 ? aText : bText, font, to: width)
                rect(x, layout.specsBase - 8, 8, 8, index == 0 ? theme.amber : theme.blue)
                cap(text, mono(12, .medium), size: 12, color: theme.ink, x: x + 20, base: layout.specsBase)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Spec A, \(aText). Spec B, \(bText).")
    }

    private func roundsBlock(_ layout: RevealLayout, clock: RevealClock, phase: Double) -> some View {
        let grid = page.grid
        let outcomes = result.outcomes
        let visible = ease(phase, clock.strokesAt, clock.strokesAt + 0.05)
        return Surface {
            label("Rounds", theme, x: grid.x(1), base: layout.roundsBase, size: 9.5, color: theme.ink, bold: true)
            if !outcomes.isEmpty {
                label(
                    "Tall, X identified  \u{00B7}  short, missed", theme, x: grid.x(2), base: layout.roundsBase, size: 9)
            }
            cap(
                ResultText.plainChance(result.pValue), HN.f("Regular", 13), size: 13, color: theme.ink.opacity(0.7),
                x: grid.margin, base: layout.roundsBase, width: grid.content, trailing: true)
            ForEach(outcomes.indices, id: \.self) { index in
                let shown = phase >= clock.strokesAt + Double(index) * RevealClock.strokeInterval
                let right = outcomes[index]
                let h = right ? layout.tallHeight : layout.shortHeight
                rect(grid.x(index + 1), layout.strokeBottom - h, 4, h, right ? theme.ink : theme.accent)
                    .opacity(shown ? 1 : 0)
            }
        }
        .opacity(visible)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(result.correct) of \(result.rounds) rounds identified. \(ResultText.plainChance(result.pValue))")
    }

    // MARK: Actions

    private var actions: [ActionItem] {
        var items = [
            ActionItem(
                id: "copy", title: copied ? "Copied" : "Copy result", keys: "\u{21E7}\u{2318}C",
                shortcut: KeyboardShortcut("c", modifiers: [.command, .shift]), hint: "Copies the result as plain text.",
                action: copy),
            ActionItem(
                id: "again", title: "Run again", keys: "\u{21E7}\u{2318}R",
                shortcut: KeyboardShortcut("r", modifiers: [.command, .shift]), hint: "Runs the same test again.",
                action: model.runAgain),
        ]
        switch result.verdict {
        case .canTell:
            let possible = model.canMakeHarder
            items.append(ActionItem(
                id: "harder", title: "Make it harder", keys: "\u{2318}D", shortcut: KeyboardShortcut("d"), enabled: possible,
                reason: possible ? nil : "These are already as close as Tell can make them.",
                hint: "Moves B halfway toward A on the Bench.", action: model.makeHarder))
        case .tooClose:
            items.append(ActionItem(
                id: "run24", title: "Run 24 rounds", keys: "\u{2318}D", shortcut: KeyboardShortcut("d"),
                enabled: model.canRun24, hint: "Runs the same test again with 24 rounds for a firmer answer.",
                action: model.run24))
        case .guessing:
            items.append(ActionItem(
                id: "new", title: "New test", keys: "\u{2318}N", shortcut: KeyboardShortcut("n"),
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
        guard !reduceMotion, model.screen.isResult else {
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
        guard !soundPlayed, model.screen.isResult, frozenPhase == nil else { return }
        soundPlayed = true
        model.sound.verdict()
    }
}

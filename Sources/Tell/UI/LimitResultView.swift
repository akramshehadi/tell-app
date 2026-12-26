import SwiftUI
import TellCore

/// The finding of a Limit test: the headline, the figures, the staircase drawn left to right, then the
/// threshold line setting with the verdict sound. Any key or click skips to the end.
struct LimitResultView: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let model: AppModel
    let entry: LogEntry
    let reference: MotionSpec
    let result: LimitResult
    var frozenPhase: Double?

    static let drawDuration = 0.6
    static let settleDuration = 0.18

    @State private var start = Date()
    @State private var finished = false
    @State private var soundPlayed = false
    @State private var copied = false
    @FocusState private var focus: String?

    var body: some View {
        let summary = LimitText.summary(result, reference: reference)
        let fit = LimitLayout.fittingSize(summary.headline, width: page.grid.content)
        let layout = LimitLayout(page: page, headlineFit: fit, hasStopped: summary.stopped != nil)
        TimelineView(.animation(paused: finished || frozenPhase != nil)) { context in
            let phase = frozenPhase ?? (finished ? .infinity : context.date.timeIntervalSince(start))
            let progress = ease(CGFloat(phase), 0, Self.drawDuration)
            let threshold = ease(CGFloat(phase), Self.drawDuration, Self.drawDuration + Self.settleDuration)
            Surface {
                LimitContent(result: result, summary: summary, layout: layout, progress: progress, threshold: threshold)
                ActionRow(items: actions, y: layout.actionsY, height: layout.actionsHeight, focus: $focus)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onChange(of: model.revealSkipRequested) { finish() }
        .task(id: model.revealToken) { await run() }
        .onDisappear { model.revealRunning = false }
    }

    private var actions: [ActionItem] {
        [
            ActionItem(
                id: "copy", title: copied ? "Copied" : "Copy result", keys: "\u{21E7}\u{2318}C",
                hint: "Copies the result as plain text.", action: copy),
            ActionItem(
                id: "save", title: "Save card", keys: "\u{2318}S", enabled: model.canSaveCard,
                hint: "Saves the result as a picture.", action: model.saveCard),
            ActionItem(
                id: "again", title: "Run again", keys: "\u{21E7}\u{2318}R", hint: "Runs the same test again.",
                action: model.runAgain),
            ActionItem(
                id: "new", title: "New test", keys: "\u{2318}N", enabled: model.canNewTest,
                hint: "Goes back to the Bench.", action: model.newTest),
        ]
    }

    private func copy() {
        model.copyResult()
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            copied = false
        }
    }

    private func run() async {
        start = Date()
        finished = false
        soundPlayed = false
        guard !reduceMotion, model.screen.isResult, frozenPhase == nil else {
            finish()
            return
        }
        model.revealRunning = true
        try? await Task.sleep(for: .seconds(Self.drawDuration))
        guard !Task.isCancelled else { return }
        playVerdictSound()
        try? await Task.sleep(for: .seconds(Self.settleDuration))
        guard !Task.isCancelled else { return }
        finish()
    }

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

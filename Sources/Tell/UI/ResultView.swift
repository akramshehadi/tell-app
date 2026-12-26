import SwiftUI
import TellCore

/// A finished test: the reveal for Tell, a plain readout for Limit. The Logbook shows the same two.
struct ResultView: View {
    let model: AppModel
    let entry: LogEntry
    @Environment(\.frozenPhase) private var frozenPhase

    var body: some View {
        switch entry.kind {
        case let .tell(a, b, aText, bText, result):
            RevealView(model: model, entry: entry, a: a, b: b, aText: aText, bText: bText, result: result, frozenPhase: frozenPhase)
        case let .limit(_, _, result):
            LimitResultView(model: model, entry: entry, result: result)
        }
    }
}

/// The staircase's finding, set plainly: the threshold as a figure, the sentence, the counts and the actions.
struct LimitResultView: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @FocusState private var focus: String?

    let model: AppModel
    let entry: LogEntry
    let result: LimitResult

    var body: some View {
        let grid = page.grid
        let lines = (model.resultText ?? "").split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        Surface {
            label("Smallest change you can feel", theme, x: grid.x(1), base: 96, size: 10)
            cap(figure, HN.f("Bold", 96), size: 96, color: theme.ink, x: grid.x(1), base: 190, tracking: -3.4,
                lsb: bearing(String(figure.prefix(1)), "HelveticaNeue-Bold", 96))
            rect(grid.margin, 226, grid.content, 2, theme.ink)
            ForEach(lines.indices, id: \.self) { index in
                let size: CGFloat = index == 1 ? 12 : (index == 2 ? 22 : 12)
                cap(
                    lines[index], index == 2 ? HN.f("Medium", 22) : mono(size, index == 1 ? .medium : .regular), size: size,
                    color: index >= 3 ? theme.mute : theme.ink, x: grid.x(1), base: 262 + CGFloat(index) * 34,
                    width: grid.content)
            }
            ActionRow(items: items, y: max(430, page.height - 112), height: 48, focus: $focus)
        }
    }

    private var figure: String {
        switch result.dimension {
        case .duration:
            if result.hitCeiling { return "Over 100%" }
            if result.hitFloor { return "Under 0.5%" }
            return "\(Int((result.threshold * 100).rounded()))%"
        case .bounce:
            if result.hitCeiling { return "Over the range" }
            if result.hitFloor { return "Under 0.005" }
            return String(format: "%.2f", result.threshold)
        }
    }

    private var items: [ActionItem] {
        [
            ActionItem(
                id: "copy", title: "Copy result", keys: "\u{21E7}\u{2318}C",
                shortcut: KeyboardShortcut("c", modifiers: [.command, .shift]), hint: "Copies the result as plain text.",
                action: model.copyResult),
            ActionItem(
                id: "again", title: "Run again", keys: "\u{21E7}\u{2318}R",
                shortcut: KeyboardShortcut("r", modifiers: [.command, .shift]), hint: "Runs the same test again.",
                action: model.runAgain),
            ActionItem(
                id: "new", title: "New test", keys: "\u{2318}N", shortcut: KeyboardShortcut("n"), enabled: model.canNewTest,
                hint: "Goes back to the Bench.", action: model.newTest),
        ]
    }
}

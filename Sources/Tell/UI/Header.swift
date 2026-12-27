import SwiftUI
import TellCore

/// The rule, the product name, the screen's name, and the right end of the rule's line is the navigation slot: the
/// one place to go next, on every screen except the running test. The test's own summary sits where the Bench's
/// Examples menu sits, and gives way when the slot leaves it no room.
struct Header: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let model: AppModel
    let focus: FocusID

    private static let slotWidth: CGFloat = 80
    private static let menuInset: CGFloat = 3.5

    var body: some View {
        let grid = page.grid
        Surface {
            rect(grid.margin, 26, grid.content, 2, theme.ink)
            label("Tell", theme, x: grid.x(1), base: 49, size: 11, color: theme.ink, bold: true)
            let title = section(grid)
            label(title, theme, x: grid.x(5), base: 49, size: 11, color: theme.ink)
            if model.screen == .bench {
                examples(grid)
            } else if let echo {
                let avail = grid.right - Self.slotWidth - 24 - grid.x(8)
                if echoWidth(echo) <= avail && Self.width(title) + 24 <= grid.x(8) - grid.x(5) {
                    label(echo, theme, x: grid.x(8), base: 49, size: 11)
                }
            }
            if let nav {
                PlacedButton(
                    id: nav.id, x: grid.right - Self.slotWidth, y: 38, w: Self.slotWidth, h: 16, enabled: nav.enabled,
                    label: nav.title, hint: nav.hint, mark: .underline, focus: focus, action: nav.action
                ) {
                    label(
                        nav.title, theme, x: 0, base: 11, size: 11, color: nav.enabled ? theme.ink : theme.mute,
                        width: Self.slotWidth, trailing: true)
                }
            }
        }
        .frame(height: 60, alignment: .topLeading)
    }

    private struct Nav {
        let id: String
        let title: String
        let hint: String
        let enabled: Bool
        let action: () -> Void
    }

    /// Where to go from here. Nothing while a test runs: leaving it is End the test, not a link.
    private var nav: Nav? {
        switch model.screen {
        case .tell, .limit: return nil
        case .bench:
            return Nav(
                id: "logbook", title: "Logbook", hint: "Shows the tests you have kept.", enabled: model.canShow(.logbook),
                action: { model.show(.logbook) })
        case .logbook where model.openedEntry != nil:
            return Nav(
                id: "logbook", title: "Logbook", hint: "Closes this entry and returns to the Logbook. Escape does the same.",
                enabled: model.canCloseEntry, action: model.closeEntry)
        case .logbook, .tellResult, .limitResult:
            return Nav(
                id: "bench", title: "Bench", hint: "Goes back to the Bench.", enabled: model.canShow(.bench),
                action: { model.show(.bench) })
        }
    }

    /// The two tests share one rule for dropping their summary: the longer of the two summaries decides for both,
    /// so the window width where the text disappears is the same going from one test to the other.
    private static func width(_ text: String) -> CGFloat { hnWidth(text.uppercased(), "HelveticaNeue-Medium", 11, tracking: 1.6) }

    private func echoWidth(_ echo: String) -> CGFloat {
        func width(_ text: String) -> CGFloat { Self.width(text) }
        guard model.screen.isTest else { return width(echo) }
        let dot = "  \u{00B7}  "
        let stimulus = model.draft.stimulus.rawValue.capitalized
        let blind = [stimulus, "Blind test", "00 rounds"].joined(separator: dot)
        let limit = [stimulus, "Limit", "Duration"].joined(separator: dot)
        return max(width(blind), width(limit), width(echo))
    }

    private func examples(_ grid: Grid) -> some View {
        Menu {
            ForEach(Examples.all) { example in
                Button(example.name) { model.loadExample(example) }
            }
        } label: {
            label("Examples \u{25BE}", theme, x: 0, base: 11, size: 11, color: theme.ink)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .accessibilityLabel("Examples").accessibilityHint("Loads a ready-made pair of animations.")
        // The menu button insets its label, so the button starts that far left of the column for the text to start on it.
        .offset(x: grid.x(8) - Self.menuInset, y: 38)
    }

    /// A fresh result says it is kept when the words fit before the echo's column, and says only "Result" when not.
    private func section(_ grid: Grid) -> String {
        if model.screen.isResult && model.resultKept {
            let kept = "Result  \u{00B7}  Kept in the logbook"
            if Self.width(kept) <= grid.x(8) - grid.x(5) - 24 { return kept }
        }
        if let entry = model.openedEntry, model.screen == .logbook {
            let dated = "Entry  \u{00B7}  \(LogText.dateTime(entry.date))"
            if Self.width(dated) <= grid.right - Self.slotWidth - 24 - grid.x(5) { return dated }
        }
        return section
    }

    private var section: String {
        switch model.screen {
        case .bench: return "Bench"
        case .tell: return "Test"
        case .limit: return "Limit"
        case .tellResult, .limitResult: return "Result"
        case .logbook:
            return model.openedEntry == nil ? "Logbook" : "Entry"
        }
    }

    private var echo: String? {
        let dot = "  \u{00B7}  "
        let stimulus = model.draft.stimulus.rawValue.capitalized
        switch model.screen {
        case .bench: return nil
        case .tell: return [stimulus, "Blind test", "\(model.tell?.rounds ?? model.draft.rounds) rounds"].joined(separator: dot)
        case .limit: return [stimulus, "Limit", model.draft.limitDimension == .duration ? "Duration" : "Bounce"].joined(separator: dot)
        case let .tellResult(entry), let .limitResult(entry): return Self.echo(of: entry, dot: dot)
        case .logbook:
            if let entry = model.openedEntry { return Self.echo(of: entry, dot: dot) }
            let all = model.logbook.entries
            if all.isEmpty { return nil }
            let tells = all.filter { if case .tell = $0.kind { return true } else { return false } }.count
            return "\(all.count) \(all.count == 1 ? "test" : "tests")\(dot)\(tells) blind, \(all.count - tells) limit"
        }
    }

    private static func echo(of entry: LogEntry, dot: String) -> String {
        let stimulus = entry.stimulus.capitalized
        switch entry.kind {
        case let .tell(_, _, _, _, result): return [stimulus, "Blind test", "\(result.rounds) rounds"].joined(separator: dot)
        case let .limit(_, _, result):
            return [stimulus, "Limit", result.dimension == .duration ? "Duration" : "Bounce"].joined(separator: dot)
        }
    }
}

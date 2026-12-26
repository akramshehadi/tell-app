import SwiftUI
import TellCore

/// The rule, the product name, the section, and at the right either the test's own summary or, on the Bench,
/// the two places the Bench leads to.
struct Header: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let model: AppModel
    let focus: FocusID

    var body: some View {
        let grid = page.grid
        Surface {
            rect(grid.margin, 26, grid.content, 2, theme.ink)
            if model.screen == .logbook, model.openedEntry != nil {
                backControl(grid)
            } else {
                label("Tell", theme, x: grid.x(1), base: 49, size: 11, color: theme.ink, bold: true)
            }
            label(section, theme, x: grid.x(5), base: 49, size: 11, color: theme.ink)
            if model.screen == .bench {
                benchLinks(grid)
            } else if let echo {
                label(echo, theme, x: grid.x(8), base: 49, size: 11, width: grid.w(5), trailing: true)
            }
        }
        .frame(height: 60, alignment: .topLeading)
    }

    /// An open Logbook entry is a screen of its own, so it carries its own way back.
    private func backControl(_ grid: Grid) -> some View {
        let word = "\u{2190} Logbook"
        let width = hnWidth(word.uppercased(), "HelveticaNeue-Bold", 11, tracking: 1.6)
        return PlacedButton(
            id: "back", x: grid.x(1), y: 38, w: width + 40, h: 16, enabled: model.canCloseEntry, label: "Back to Logbook",
            hint: "Closes this entry and returns to the Logbook. Escape does the same.", mark: .underline, focus: focus,
            action: model.closeEntry
        ) {
            label(word, theme, x: 0, base: 11, size: 11, color: theme.ink, bold: true)
            label("Esc", theme, x: width + 8, base: 11, size: 10, color: theme.mute)
        }
    }

    private func benchLinks(_ grid: Grid) -> some View {
        Surface {
            Menu {
                ForEach(Examples.all) { example in
                    Button(example.name) { model.loadExample(example) }
                }
            } label: {
                label("Examples \u{25BE}", theme, x: 0, base: 11, size: 11, color: theme.ink)
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .accessibilityLabel("Examples").accessibilityHint("Loads a ready-made pair of animations.")
            .offset(x: grid.x(8), y: 38)
            PlacedButton(
                id: "logbook", x: grid.right - 80, y: 38, w: 80, h: 16, enabled: model.canShow(.logbook), label: "Logbook",
                hint: "Shows the tests you have kept.", mark: .underline, focus: focus,
                action: { model.show(.logbook) }
            ) {
                label("Logbook", theme, x: 0, base: 11, size: 11, color: model.canShow(.logbook) ? theme.ink : theme.mute, width: 80, trailing: true)
            }
        }
    }

    private var section: String {
        switch model.screen {
        case .bench: return "Bench"
        case .tell: return "Test"
        case .limit: return "Limit"
        case .tellResult, .limitResult: return "Result"
        case .logbook:
            guard let entry = model.openedEntry else { return "Logbook" }
            return "Logbook  \u{00B7}  \(LogText.day(entry.date))"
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

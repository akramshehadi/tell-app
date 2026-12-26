import SwiftUI
import TellCore

/// Finished tests, newest first. A row opens its plate or staircase in place.
struct LogbookView: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @Environment(\.undoManager) private var undoManager
    @FocusState private var focus: String?

    let model: AppModel

    var body: some View {
        if let entry = model.currentEntry {
            detail(entry)
        } else if model.logbook.entries.isEmpty {
            empty
        } else {
            list
        }
    }

    private var empty: some View {
        let grid = page.grid
        return Surface {
            cap("Nothing here yet.", HN.f("Bold", 64), size: 64, color: theme.ink, x: grid.x(1), base: 130, tracking: -2.4)
            cap("Finished tests are kept here, on this Mac.", HN.f("Medium", 22), size: 22, color: theme.mute, x: grid.x(1), base: 190)
            PlacedButton(
                id: "bench", x: grid.x(1), y: 224, w: 220, h: 48, label: "Go to the Bench", hint: "Returns to the Bench.",
                focus: $focus, action: { model.newTest() }
            ) {
                frameRect(0, 0, 220, 48, theme.ink, 2)
                cap("Go to the Bench", HN.f("Medium", 15), size: 15, color: theme.ink, x: 20, base: 29)
            }
        }
    }

    private var list: some View {
        let grid = page.grid
        let entries = model.logbook.entries
        let rowHeight: CGFloat = 56
        return Surface {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(entries) { entry in
                        row(entry, grid: grid, height: rowHeight)
                    }
                }
                .padding(.top, 8)
            }
            .scrollIndicators(.never)
            .frame(width: grid.content, height: max(0, page.height - 72 - 24))
            .offset(x: grid.margin, y: 72)
            .accessibilityLabel("Logbook")
        }
        .onDeleteCommand {
            if let id = model.selectedEntryID { model.delete(entryID: id, undoManager: undoManager) }
        }
    }

    private func row(_ entry: LogEntry, grid: Grid, height: CGFloat) -> some View {
        let (kind, summary) = Self.describe(entry)
        let date = entry.date.formatted(date: .abbreviated, time: .shortened)
        return Button { model.open(entry: entry) } label: {
            ZStack(alignment: .topLeading) {
                rect(0, 0, grid.content, 1, theme.hair)
                cap(date, mono(12), size: 12, color: theme.mute, x: 0, base: 34)
                cap(kind, HN.f("Bold", 15), size: 15, color: theme.ink, x: grid.pitch * 3, base: 34)
                cap(summary, HN.n("Medium", 15), size: 15, color: theme.ink, x: grid.pitch * 5, base: 34)
            }
            .frame(width: grid.content, height: height, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(FlatButtonStyle())
        .focusEffectDisabled()
        .accessibilityLabel("\(date), \(kind), \(summary)")
        .accessibilityHint("Opens the result.")
    }

    private func detail(_ entry: LogEntry) -> some View {
        let grid = page.grid
        return Surface {
            ResultView(model: model, entry: entry)
            PlacedButton(
                id: "back", x: grid.x(1), y: 50, w: 120, h: 16, label: "Back to the list", hint: "Returns to the list of tests.",
                mark: .underline, focus: $focus, action: { model.selectedEntryID = nil }
            ) {
                label("\u{2039} Logbook", theme, x: 0, base: 12, size: 10, color: theme.ink)
            }
            PlacedButton(
                id: "delete", x: grid.right - 140, y: 50, w: 140, h: 16, label: "Delete this entry",
                hint: "Removes it from the Logbook. Undo brings it back.", mark: .underline, focus: $focus,
                action: { model.delete(entryID: entry.id, undoManager: undoManager) }
            ) {
                label("Delete entry", theme, x: 0, base: 12, size: 10, color: theme.ink, width: 140, trailing: true)
            }
        }
    }

    private static func describe(_ entry: LogEntry) -> (String, String) {
        switch entry.kind {
        case let .tell(_, _, _, _, result):
            return ("Tell", "\(result.correct) of \(result.rounds), p = \(Stats.formatP(result.pValue))")
        case let .limit(_, _, result):
            let value = result.dimension == .duration
                ? "\(Int((result.threshold * 100).rounded()))% in duration" : "\(String(format: "%.2f", result.threshold)) in bounce"
            return ("Limit", value)
        }
    }
}

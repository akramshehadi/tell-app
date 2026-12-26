import SwiftUI
import TellCore

/// Finished tests, newest first, as a ruled table. Return or a double click opens one in place.
struct LogbookView: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @Environment(\.forcedFocus) private var forced
    @FocusState private var focus: String?

    let model: AppModel
    /// Fixed for snapshots, which render outside a window; nil in the app.
    var now: Date?

    var body: some View {
        if let entry = model.openedEntry {
            ResultView(model: model, entry: entry)
        } else if model.logbook.entries.isEmpty {
            empty
        } else {
            table
        }
    }

    // MARK: Empty

    private var empty: some View {
        let grid = page.grid
        let size = min(76, LimitLayout.fittingSize("No tests yet", width: grid.content))
        return Surface {
            cap(
                "No tests yet.", HN.f("Bold", size), size: size, color: theme.ink, x: grid.x(1), base: 72 + size * 0.714 + 24,
                tracking: -0.034 * size, lsb: bearing("N", "HelveticaNeue-Bold", size))
            .accessibilityAddTraits(.isHeader)
            cap(
                "Finished tests are kept here, on this Mac.", HN.f("Medium", 22), size: 22, color: theme.mute, x: grid.x(1),
                base: 72 + size * 0.714 + 24 + 56, width: grid.content)
            ActionRow(
                items: [
                    ActionItem(
                        id: "new", title: "New test", keys: "\u{2318}N", hint: "Goes back to the Bench.", action: model.newTest)
                ], y: 72 + size * 0.714 + 24 + 96, height: 48, focus: $focus)
        }
    }

    // MARK: Table

    private var table: some View {
        let grid = page.grid
        let entries = model.logbook.entries
        let layout = LimitLayout(page: page, headlineFit: 200)
        let listTop: CGFloat = 214
        let actionsY = layout.actionsY
        let columns: [(String, Int, Bool)] = [
            ("Date", 1, false), ("Result", 3, false), ("Specs", 6, false), ("Count", 11, false), ("Chance", 12, true),
        ]
        let reference = now ?? Date()
        return Surface {
            cap(
                "Logbook", HN.f("Bold", 72), size: 72, color: theme.ink, x: grid.x(1), base: 140, tracking: -2.4,
                lsb: bearing("L", "HelveticaNeue-Bold", 72))
            .accessibilityAddTraits(.isHeader)
            rect(grid.margin, 168, grid.content, 2, theme.ink)
            ForEach(columns.indices, id: \.self) { index in
                let column = columns[index]
                label(
                    column.0, theme, x: grid.x(column.1) + (column.1 == 11 ? -Grid.gutter : (column.2 ? -LogbookRow.pad : LogbookRow.pad)), base: 196, size: 9.5,
                    width: column.2 ? grid.w(1) : nil, trailing: column.2)
            }
            rect(grid.margin, listTop - 1, grid.content, 1, theme.ink)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(entries.indices, id: \.self) { index in
                            let entry = entries[index]
                            LogbookRow(
                                entry: entry, row: LogText.row(for: entry, now: reference),
                                selected: entry.id == model.selectedEntryID, showsRule: index > 0,
                                focused: (focus == "list" && FocusVisibility.shared.keyboard) || forced == "list",
                                select: { model.selectedEntryID = entry.id; focus = "list" },
                                open: { model.open(entry: entry) }
                            )
                            .id(entry.id)
                        }
                        theme.ink.frame(width: grid.content, height: 1).frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .scrollIndicators(.automatic)
                .onChange(of: model.selectedEntryID) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
                .onAppear { if let id = model.selectedEntryID { proxy.scrollTo(id) } }
            }
            .frame(width: grid.content + 2 * LogbookRow.overhang, height: max(56, actionsY - 14 - listTop))
            .offset(x: grid.margin - LogbookRow.overhang, y: listTop)
            .focusable()
            .focused($focus, equals: "list")
            .focusEffectDisabled()
            .onKeyPress(.return) {
                model.openSelected()
                return .handled
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Logbook")

            ActionRow(items: actions, y: actionsY, height: layout.actionsHeight, focus: $focus)
        }
        .onAppear { if forced == nil { focus = "list" } }
    }

    private var actions: [ActionItem] {
        [
            ActionItem(
                id: "open", title: "Open", keys: "\u{21A9}", enabled: model.canOpenSelected,
                hint: "Shows the selected test.", action: model.openSelected),
            ActionItem(
                id: "copy", title: "Copy result", keys: "\u{21E7}\u{2318}C", enabled: model.canCopyResult,
                hint: "Copies the selected result as plain text.", action: model.copyResult),
            ActionItem(
                id: "save", title: "Save card", keys: "\u{2318}S", enabled: model.canSaveCard,
                hint: "Saves the selected result as a picture.", action: model.saveCard),
            ActionItem(
                id: "again", title: "Run again", keys: "\u{21E7}\u{2318}R", enabled: model.canRunAgain,
                hint: "Runs the selected test again.", action: model.runAgain),
            ActionItem(
                id: "delete", title: "Delete", keys: "\u{232B}", enabled: model.canDeleteSelected,
                reason: model.logbook.isFromNewerVersion ? "This Logbook was written by a newer Tell, so it is read-only." : nil,
                hint: "Removes the selected test. Undo brings it back.", action: model.deleteSelected),
        ]
    }
}

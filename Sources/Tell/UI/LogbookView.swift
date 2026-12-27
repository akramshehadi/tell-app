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
        let size = min(DisplayLine.titleSize, LimitLayout.fittingSize("No tests yet", width: grid.content))
        let base = DisplayLine.base(size: size)
        let noteSize = DisplayLine.subtitleSize(1)
        let noteBase = DisplayLine.subtitleBase(headlineBase: base, size: size, 1)
        let line = Text("\(Text("No tests yet").foregroundColor(theme.ink))\(Text(".").foregroundColor(theme.accent))")
        return Surface {
            cap(
                line.font(HN.f("Bold", size)).tracking(-0.034 * size), size: size, x: grid.x(1), base: base,
                lsb: bearing("N", "HelveticaNeue-Bold", size), words: "No tests yet.", display: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel("No tests yet.")
            DisplayLine.subtitle(
                "Finished tests are kept here, on this Mac.", theme: theme, size: noteSize, x: grid.x(1), base: noteBase,
                width: grid.content, secondary: true)
            ActionRow(
                items: [
                    ActionItem(
                        id: "new", title: "New test", keys: "\u{2318}N", hint: "Goes back to the Bench.", action: model.newTest)
                ], y: noteBase + 40, height: 48, focus: $focus)
        }
    }

    // MARK: Table

    private var table: some View {
        let grid = page.grid
        let entries = model.logbook.entries
        let layout = LimitLayout(page: page, headlineFit: 200)
        let titleBase = DisplayLine.base(size: DisplayLine.titleSize)
        let ruleY = titleBase + 28
        let listTop = ruleY + 46
        let actionsY = layout.actionsY
        let columns: [(String, Int, Bool)] = [
            ("Date", 1, false), ("Result", 3, false), ("Specs", 6, false), ("Count", 11, false), ("Chance", 12, true),
        ]
        let reference = now ?? Date()
        return Surface {
            cap(
                "Logbook", HN.f("Bold", DisplayLine.titleSize), size: DisplayLine.titleSize, color: theme.ink, x: grid.x(1),
                base: titleBase, tracking: -2.4, lsb: bearing("L", "HelveticaNeue-Bold", DisplayLine.titleSize), display: true)
            .accessibilityAddTraits(.isHeader)
            rect(grid.margin, ruleY, grid.content, 2, theme.ink)
            ForEach(columns.indices, id: \.self) { index in
                let column = columns[index]
                label(
                    column.0, theme, x: grid.x(column.1) - (column.1 == 11 ? Grid.gutter : 0), base: ruleY + 28, size: 9.5,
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
                                selected: entry.id == model.selectedEntryID,
                                showsRule: index > 0 && entries[index - 1].id != model.selectedEntryID,
                                focused: (focus == "list" && FocusVisibility.shared.keyboard) || forced == "list",
                                select: { model.selectedEntryID = entry.id; focus = "list" },
                                open: { model.open(entry: entry) }
                            )
                            .id(entry.id)
                        }
                        theme.ink.frame(width: grid.content, height: 1).frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(.horizontal, LogbookRow.bleed)
                }
                .scrollIndicators(.automatic)
                .onChange(of: model.selectedEntryID) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
                .onAppear { if let id = model.selectedEntryID { proxy.scrollTo(id) } }
            }
            .frame(width: grid.content + 2 * LogbookRow.bleed, height: max(56, actionsY - 14 - listTop))
            .offset(x: grid.margin - LogbookRow.bleed, y: listTop)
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

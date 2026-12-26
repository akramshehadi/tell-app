import SwiftUI

struct ActionItem: Identifiable {
    let id: String
    let title: String
    /// What the hint at the right of the cell reads, such as `⇧⌘C`.
    let keys: String
    var shortcut: KeyboardShortcut?
    var enabled = true
    /// Shown under the row and read as the hint while the action is disabled.
    var reason: String?
    let hint: String
    let action: () -> Void
}

/// A ruled row of actions, one per cell, each with its shortcut at the right.
struct ActionRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let items: [ActionItem]
    let y: CGFloat
    let height: CGFloat
    /// False until the reveal gets there: the cells then neither show nor take keys.
    var live = true
    let focus: FocusID

    var body: some View {
        let grid = page.grid
        let span = 12 / items.count
        Surface {
            rect(grid.margin, y, grid.content, 1, theme.ink)
            rect(grid.margin, y + height, grid.content, 1, theme.ink)
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                let x = grid.x(1 + index * span)
                let w = grid.w(span)
                let enabled = live && item.enabled
                if index > 0 { rect(x - Grid.gutter / 2, y + 1, 1, height - 1, theme.hair) }
                PlacedButton(
                    id: item.id, x: x - 12, y: y + 1, w: w + 24, h: height - 1, enabled: enabled, label: item.title,
                    hint: item.reason ?? item.hint, mark: .underline, shortcut: item.shortcut, focus: focus,
                    action: item.action
                ) {
                    cap(
                        item.title, HN.f("Medium", 15), size: 15, color: item.enabled ? theme.ink : theme.faint, x: 12,
                        base: (height - 1) / 2 + 5.5)
                    shortcutHint(item.keys, theme, x: 12, base: (height - 1) / 2 + 4, width: w)
                }
            }
            if let reason = items.first(where: { !$0.enabled })?.reason, live {
                cap(reason, mono(10.5), size: 10.5, color: theme.mute, x: grid.margin, base: y + height + 24, width: grid.content, trailing: true)
                    .accessibilityHidden(true)
            }
        }
        .opacity(live ? 1 : 0)
        .animation(.easeOut(duration: 0.12), value: live)
    }
}

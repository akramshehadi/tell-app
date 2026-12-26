import SwiftUI

struct ActionItem: Identifiable {
    let id: String
    let title: String
    /// What the hint at the right of the cell reads, such as `⇧⌘C`.
    let keys: String
    var enabled = true
    /// Shown under the row and read as the hint while the action is disabled.
    var reason: String?
    let hint: String
    /// A grey note after the title that says what the action does to the test, when the cell has room for it.
    var caption: String?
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

    /// Column spans that cover all 12 columns: the first cells take the remainder, so 5 items are 3, 3, 2, 2, 2.
    static func spans(_ count: Int) -> [Int] {
        guard count > 0 else { return [] }
        return (0..<count).map { 12 / count + ($0 < 12 % count ? 1 : 0) }
    }

    var body: some View {
        let grid = page.grid
        let spans = Self.spans(items.count)
        Surface {
            rect(grid.margin, y, grid.content, 1, theme.ink)
            rect(grid.margin, y + height, grid.content, 1, theme.ink)
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                let x = grid.x(1 + spans[..<index].reduce(0, +))
                let w = grid.w(spans[index])
                let enabled = live && item.enabled
                if index > 0 { rect(x - Grid.gutter / 2, y + 1, 1, height - 1, theme.hair) }
                PlacedButton(
                    id: item.id, x: x - 12, y: y + 1, w: w + 24, h: height - 1, enabled: enabled, label: item.title,
                    hint: item.reason ?? item.hint, mark: .underline, focus: focus,
                    action: item.action
                ) {
                    let base = (height - 1) / 2 + 5.5
                    cap(item.title, HN.f("Medium", 15), size: 15, color: item.enabled ? theme.ink : theme.mute, x: 12, base: base)
                    if let caption = item.caption {
                        // Beside the title on its baseline, and left out when the cell is too narrow to hold it clear of the keys.
                        let start = 12 + hnWidth(item.title, "HelveticaNeue-Medium", 15) + 8
                        let keys = textWidth(item.keys, NSFont.systemFont(ofSize: 11, weight: .medium))
                        if start + hnWidth(caption, "HelveticaNeue", 11) + 12 <= w - keys {
                            cap(caption, HN.f("Regular", 11), size: 11, color: theme.mute, x: start, base: base)
                        }
                    }
                    shortcutHint(item.keys, theme, x: 12, base: base - 1.5, width: w)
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

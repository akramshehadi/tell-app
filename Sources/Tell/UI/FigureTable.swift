import SwiftUI

/// One figure of the ruled table. `column` and `span` are grid columns.
struct Figure {
    let label: String
    let value: String
    var unit = ""
    /// Small words before the value, as in `under 0.1%`.
    var prefix = ""
    let column: Int
    let span: Int
}

/// The ruled table of figures: a heavy rule above, a light one below, hairline dividers between cells.
struct FigureTable: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let figures: [Figure]
    let y: CGFloat
    let height: CGFloat

    var body: some View {
        let grid = page.grid
        let valueBase = y + height - 16
        Surface {
            rect(grid.margin, y, grid.content, 2, theme.ink)
            rect(grid.margin, y + height, grid.content, 1, theme.ink)
            ForEach(figures.indices, id: \.self) { index in
                let figure = figures[index]
                let x = grid.x(figure.column)
                if index > 0 { rect(x - Grid.gutter / 2, y + 2, 1, height - 2, theme.hair) }
                label(figure.label, theme, x: x, base: y + height - 58, size: 9.5)
                cap(
                    Text("\(Text(figure.prefix.isEmpty ? "" : figure.prefix + " ").font(HN.n("Medium", 18)).foregroundColor(theme.mute))\(Text(figure.value).font(HN.n("Bold", 42)).foregroundColor(theme.ink))\(Text(figure.unit).font(HN.n("Medium", 18)).foregroundColor(theme.mute))")
                        .tracking(-1.2),
                    size: 42, x: x, base: valueBase,
                    lsb: figure.prefix.isEmpty ? bearing(String(figure.value.prefix(1)), "HelveticaNeue-Bold", 42) : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(figures.map { "\($0.label.capitalized) \($0.prefix) \($0.value)\($0.unit)" }.joined(separator: ", "))
    }
}

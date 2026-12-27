import SwiftUI

/// One figure of the ruled table. `column` and `span` are grid columns.
struct Figure {
    let label: String
    let value: String
    var unit = ""
    /// Small words before the value, as in `under 0.1%`.
    var prefix = ""
    /// What the label says when the long one does not fit its cell.
    var shortLabel: String?
    let column: Int
    let span: Int
}

/// The ruled table of figures: a heavy rule above, a light one below, hairline dividers between cells.
struct FigureTable: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    /// The numerals stay at least 1.6 times smaller than the verdict above them, so the verdict is the largest type.
    static func numeralSize(headline: CGFloat) -> CGFloat { min(42, (headline / 1.6).rounded(.down)) }

    let figures: [Figure]
    let y: CGFloat
    let height: CGFloat
    var numeral: CGFloat = 42

    var body: some View {
        let grid = page.grid
        let valueBase = y + height - 16
        let small = max(12, 18 * numeral / 42)
        let labelBase = y + height - 16 - numeral * 0.714 - 12
        Surface {
            rect(grid.margin, y, grid.content, 2, theme.ink)
            rect(grid.margin, y + height, grid.content, 1, theme.ink)
            ForEach(figures.indices, id: \.self) { index in
                let figure = figures[index]
                let x = grid.x(figure.column)
                if index > 0 { rect(x - Grid.gutter / 2, y + 2, 1, height - 2, theme.hair) }
                let cell = grid.w(figure.span) - 8
                let fits = hnWidth(figure.label.uppercased(), "HelveticaNeue-Medium", 9.5, tracking: 1.6) <= cell
                label(fits ? figure.label : (figure.shortLabel ?? figure.label), theme, x: x, base: labelBase, size: 9.5)
                cap(
                    Text("\(Text(figure.prefix.isEmpty ? "" : figure.prefix + " ").font(HN.n("Medium", small)).foregroundColor(theme.mute))\(Text(figure.value).font(HN.n("Bold", numeral)).foregroundColor(theme.ink))\(Text(figure.unit).font(HN.n("Medium", small)).foregroundColor(theme.mute))")
                        .tracking(-1.2 * numeral / 42),
                    size: numeral, x: x, base: valueBase,
                    lsb: figure.prefix.isEmpty ? bearing(String(figure.value.prefix(1)), "HelveticaNeue-Bold", numeral) : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(figures.map { "\($0.label.capitalized) \($0.prefix) \($0.value)\($0.unit)" }.joined(separator: ", "))
    }
}

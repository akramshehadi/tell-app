import SwiftUI
import TellCore

/// What a finished Limit test shows without its actions: the headline, the sentence, the figures and the
/// staircase at one moment of its drawing. The screen and the saved card both draw it.
struct LimitContent: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let result: LimitResult
    let summary: LimitSummary
    let layout: LimitLayout
    var progress: CGFloat = 1
    var threshold: CGFloat = 1

    var body: some View {
        let grid = page.grid
        let size = layout.headlineSize
        let line = Text(
            "\(Text(summary.headline).foregroundColor(theme.ink))\(Text(".").foregroundColor(summary.outcome == .ceiling ? theme.ink : theme.accent))")
        Surface {
            cap(
                line.font(HN.f("Bold", size)).tracking(LimitLayout.tracking(for: size)), size: size, x: grid.x(1),
                base: layout.headlineBase, lsb: bearing(String(summary.headline.prefix(1)), LimitLayout.postScript, size))
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(summary.headline + ".")
            cap(
                summary.detail, HN.n("Medium", 15), size: 15, color: theme.ink, x: grid.x(1), base: layout.detailBase,
                tracking: -0.1, width: grid.content)
            FigureTable(figures: figures, y: layout.tableY, height: layout.tableHeight)
            StaircasePlot(
                result: result, summary: summary, layout: layout, progress: progress, threshold: threshold)
        }
    }

    private var figures: [Figure] {
        // Without a milliseconds cell the three that remain take the width, rather than leave the fourth empty.
        let wide = summary.millisecondsCell == nil
        var cells = [
            Figure(label: "Rounds", value: "\(result.trials)", column: 1, span: wide ? 4 : 3),
            Figure(label: "Reversals", value: "\(result.reversals)", column: wide ? 5 : 4, span: wide ? 4 : 3),
            Figure(label: "Threshold", value: summary.thresholdValue, unit: summary.thresholdUnit, column: wide ? 9 : 7, span: wide ? 4 : 3),
        ]
        if let milliseconds = summary.millisecondsCell {
            let parts = milliseconds.split(separator: " ", maxSplits: 1).map(String.init)
            cells.append(Figure(label: "In milliseconds", value: parts[0], unit: " " + (parts.count > 1 ? parts[1] : ""), column: 10, span: 3))
        }
        return cells
    }
}

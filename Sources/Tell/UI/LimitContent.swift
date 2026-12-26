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
            "\(Text(summary.headline).foregroundColor(theme.ink))\(Text(".").foregroundColor(theme.accent))")
        Surface {
            cap(
                line.font(HN.f("Bold", size)).tracking(LimitLayout.tracking(for: size)), size: size, x: grid.x(1),
                base: layout.headlineBase, lsb: bearing(String(summary.headline.prefix(1)), LimitLayout.postScript, size))
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(summary.headline + ".")
            cap(
                summary.detail, HN.n("Medium", detailSize(grid)), size: detailSize(grid), color: theme.ink, x: grid.x(1),
                base: layout.detailBase, tracking: -0.1, width: grid.content)
            if let stopped = summary.stopped {
                cap(
                    stopped, HN.n("Regular", 13), size: 13, color: theme.mute, x: grid.x(1), base: layout.stoppedBase,
                    width: grid.content)
            }
            FigureTable(figures: figures, y: layout.tableY, height: layout.tableHeight)
            StaircasePlot(
                result: result, summary: summary, layout: layout, progress: progress, threshold: threshold)
        }
    }

    /// The sentence is one line; a narrow window sets it smaller rather than past the margin.
    private func detailSize(_ grid: Grid) -> CGFloat {
        let wide = hnWidth(summary.detail, "HelveticaNeue-Medium", 15, tracking: -0.1)
        return wide > grid.content ? max(12, (15 * grid.content / wide * 2).rounded(.down) / 2) : 15
    }

    private var figures: [Figure] {
        // Without a milliseconds cell the three that remain take the width, rather than leave the fourth empty.
        let wide = summary.millisecondsCell == nil
        var cells = [
            Figure(label: "Rounds", value: "\(result.trials)", column: 1, span: wide ? 4 : 3),
            Figure(label: "Turns", value: "\(result.reversals)", column: wide ? 5 : 4, span: wide ? 4 : 3),
            Figure(label: "Threshold", value: summary.thresholdValue, unit: summary.thresholdUnit, column: wide ? 9 : 7, span: wide ? 4 : 3),
        ]
        if let milliseconds = summary.millisecondsCell {
            let parts = milliseconds.split(separator: " ", maxSplits: 1).map(String.init)
            cells.append(Figure(label: "Duration change", value: parts[0], unit: " " + (parts.count > 1 ? parts[1] : ""), column: 10, span: 3))
        }
        return cells
    }
}

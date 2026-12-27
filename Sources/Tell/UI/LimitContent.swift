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
                base: layout.headlineBase, lsb: bearing(String(summary.headline.prefix(1)), LimitLayout.postScript, size),
                words: summary.headline + ".", display: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(summary.headline + ".")
            ForEach(layout.detailLines.indices, id: \.self) { index in
                DisplayLine.subtitle(
                    layout.detailLines[index], theme: theme, size: layout.detailSize, x: grid.x(1),
                    base: layout.detailBase + CGFloat(index) * layout.detailStep, width: grid.content)
            }
            if let stopped = summary.stopped {
                DisplayLine.subtitle(
                    stopped, theme: theme, size: layout.detailSize, x: grid.x(1), base: layout.stoppedBase, width: grid.content, secondary: true)
            }
            FigureTable(
                figures: figures, y: layout.tableY, height: layout.tableHeight,
                numeral: FigureTable.numeralSize(headline: layout.headlineSize))
            StaircasePlot(
                result: result, summary: summary, layout: layout, progress: progress, threshold: threshold)
        }
    }

    /// Four cells of three columns whatever the outcome, so the dividers fall where the four actions' dividers do.
    private var figures: [Figure] {
        [
            Figure(label: "Rounds", value: "\(result.trials)", column: 1, span: 3),
            Figure(label: "Turns", value: "\(result.reversals)", column: 4, span: 3),
            Figure(label: summary.changeLabel, value: summary.changeValue, unit: summary.changeUnit, column: 7, span: 3),
            Figure(
                label: "Smallest tried", value: summary.smallestTriedValue, unit: summary.smallestTriedUnit, column: 10, span: 3),
        ]
    }
}

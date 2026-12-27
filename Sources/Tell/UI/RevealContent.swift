import SwiftUI
import TellCore

/// What a finished blind test shows, without its actions: the verdict, the figures, the plate, the specs and the
/// round strokes at one moment (`phase`) of the reveal. The screen and the saved card both draw it.
struct RevealContent: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let a: MotionSpec, b: MotionSpec
    let aText: String, bText: String
    let result: TellResult
    /// The stage travel the test was played on, in points; every gap in points is read against it.
    let travel: Double
    let plate: PlateGeometry
    let axis: PlateAxis
    let layout: RevealLayout
    let clock: RevealClock
    let headline: Headline
    let phase: Double
    /// The card sets the specs in full itself, so it leaves the shortened line out.
    var showsSpecs = true

    var body: some View {
        let grid = page.grid
        let verdict = ease(phase, clock.verdictAt, clock.verdictAt + RevealClock.verdictFade)
        Surface {
            headline.view(theme: theme, layout: layout, x: grid.x(1)).opacity(verdict)
            FigureTable(
                figures: figures, y: layout.tableY, height: layout.tableHeight,
                numeral: FigureTable.numeralSize(headline: layout.headlineSize)
            ).opacity(verdict)
            RevealPlate(a: a, b: b, travel: travel, plate: plate, axis: axis, layout: layout, clock: clock, phase: phase)
            if showsSpecs { specsLine.opacity(ease(phase, clock.specsAt, clock.specsAt + 0.12)) }
            roundsBlock
        }
    }

    private var figures: [Figure] {
        let chance = Stats.chancePercent(result.pValue)
        let under = chance.hasPrefix("under ")
        // Four cells of three columns, so the dividers fall where the four actions' dividers do.
        return [
            Figure(label: "Correct", value: "\(result.correct)", unit: " of \(result.rounds)", column: 1, span: 3),
            Figure(
                label: "Guessing does this well", value: under ? String(chance.dropFirst(6)) : chance, unit: " of the time",
                prefix: under ? "under" : "", column: 4, span: 3),
            Figure(label: "Largest gap", value: ResultText.gapPoints(result.gap, travel: travel), unit: " pt", column: 7, span: 3),
            Figure(label: "Gap at", value: "\(Int((result.gap.time * 1000).rounded()))", unit: " ms", column: 10, span: 3),
        ]
    }

    private var specsLine: some View {
        let grid = page.grid
        let stacked = layout.legendLines == 2
        let width = stacked ? grid.content - 40 : grid.w(6) - 40
        return ZStack(alignment: .topLeading) {
            ForEach(0..<2, id: \.self) { index in
                let x = grid.x(index == 0 || stacked ? 1 : 7)
                let base = layout.specsBase + (stacked && index == 1 ? RevealLayout.legendLineHeight : 0)
                let text = middleTruncated(index == 0 ? aText : bText, RevealLayout.legendFont, to: width, leastCut: 4)
                rect(x, base - 8, 8, 8, index == 0 ? theme.amber : theme.blue)
                label(index == 0 ? "A" : "B", theme, x: x + 20, base: base, size: 9, color: theme.ink, bold: true)
                cap(text, mono(12, .medium), size: 12, color: theme.ink, x: x + 40, base: base)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Spec A, \(aText). Spec B, \(bText).")
    }

    private var roundsBlock: some View {
        let grid = page.grid
        let outcomes = result.outcomes
        let visible = ease(phase, clock.strokesAt, clock.strokesAt + 0.05)
        return Surface {
            label("Rounds", theme, x: grid.x(1), base: layout.roundsBase, size: 9.5, color: theme.ink, bold: true)
            if !outcomes.isEmpty {
                label(
                    "Tall, X identified  \u{00B7}  short, missed", theme, x: grid.x(2), base: layout.roundsBase, size: 9)
            }
            cap(
                ResultText.plainChance(result.pValue), HN.f("Regular", 13), size: 13, color: theme.ink.opacity(0.7),
                x: grid.margin, base: layout.roundsBase, width: grid.content, trailing: true)
            ForEach(outcomes.indices, id: \.self) { index in
                let shown = phase >= clock.strokesAt + Double(index) * RevealClock.strokeInterval
                let right = outcomes[index]
                let h = right ? layout.tallHeight : layout.shortHeight
                rect(grid.x(index + 1), layout.strokeBottom - h, 4, h, theme.ink)
                    .opacity(shown ? 1 : 0)
            }
        }
        .opacity(visible)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(result.correct) of \(result.rounds) rounds identified. \(ResultText.plainChance(result.pValue))")
    }
}

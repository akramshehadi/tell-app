import SwiftUI
import TellCore

/// The saved card: one result on paper, 1200 x 750 pt, always light. The same drawing as the result screen at its
/// final state, with both specs set in full and a line of provenance in place of the buttons.
struct CardView: View {
    static let size = CGSize(width: 1200, height: 750)
    /// The strip under the strokes that holds the specs in full and the provenance line.
    private static let foot: CGFloat = 120
    private static let page = Page(size: CGSize(width: 1200, height: size.height + Page.titleBar))

    let entry: LogEntry
    let theme = Theme.light

    var body: some View {
        let page = Self.page
        let grid = page.grid
        ZStack(alignment: .topLeading) {
            theme.bg
            content(page: page)
            Surface {
                label("Tell", theme, x: grid.x(1), base: 44, size: 11, color: theme.ink, bold: true)
                cap(
                    LogText.day(entry.date).uppercased(), HN.f("Medium", 11), size: 11, color: theme.mute, x: grid.margin,
                    base: 44, tracking: 1.6, width: grid.content, trailing: true)
                specs(grid: grid, y: specBase(page: page))
                cap(
                    footnote, HN.f("Regular", 11), size: 11, color: theme.mute, x: grid.x(1), base: page.height - 22,
                    width: grid.content)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .environment(\.theme, theme)
        .environment(\.page, page)
    }

    @ViewBuilder private func content(page: Page) -> some View {
        switch entry.kind {
        case let .tell(a, b, aText, bText, result):
            let axis = PlateAxis(page: page, reach: PlateGeometry.reach(a: a, b: b))
            let plate = PlateGeometry(a: a, b: b, exposureCount: 14, travel: Double(axis.travel))
            let clock = RevealClock(window: plate.window, rounds: result.rounds)
            let headline = Headline(verdict: result.verdict, width: page.grid.content, rounds: result.rounds)
            let layout = RevealLayout(page: page, headlineFit: headline.fittingSize, hasNote: headline.note != nil, foot: Self.foot)
            RevealContent(
                a: a, b: b, aText: aText, bText: bText, result: result, travel: entry.travel, plate: plate, axis: axis, layout: layout, clock: clock,
                headline: headline, phase: .infinity, showsSpecs: false)
        case let .limit(reference, _, result):
            let summary = LimitText.summary(result, reference: reference)
            let fit = LimitLayout.fittingSize(summary.headline, width: page.grid.content)
            LimitContent(result: result, summary: summary, layout: LimitLayout(page: page, headlineFit: fit, hasStopped: summary.stopped != nil))
        }
    }

    /// Under the strip of rounds on a Tell card, where the reveal screen has its shortened line; at the foot for Limit.
    private func specBase(page: Page) -> CGFloat {
        guard case let .tell(_, _, _, _, result) = entry.kind else { return page.height - 90 }
        let headline = Headline(verdict: result.verdict, width: page.grid.content, rounds: result.rounds)
        let layout = RevealLayout(page: page, headlineFit: headline.fittingSize, hasNote: headline.note != nil, foot: Self.foot)
        return layout.strokeBottom + 38
    }

    private var footnote: String {
        let rate = "\(Int(entry.refreshRate.rounded())) Hz display."
        switch entry.kind {
        case let .tell(_, _, _, _, result): return "Blind test, \(result.rounds) rounds. A, B and a hidden X. \(rate)"
        case let .limit(_, _, result): return "Staircase test, \(result.trials) rounds. A against altered copies of A. \(rate)"
        }
    }

    private var specTexts: [(String, Color, String)] {
        switch entry.kind {
        case let .tell(_, _, aText, bText, _): return [("A", theme.amber, aText), ("B", theme.blue, bText)]
        case let .limit(_, referenceText, _): return [("Reference", theme.ink, referenceText)]
        }
    }

    /// Every spec in full, wrapped to its column and shrunk a little before it would need a fifth line.
    private func specs(grid: Grid, y base: CGFloat) -> some View {
        let items = specTexts
        let columns = items.count
        let width = columns == 1 ? grid.content - 20 : grid.w(6) - 40
        return Surface {
            ForEach(items.indices, id: \.self) { index in
                let (name, tint, text) = items[index]
                let x = columns == 1 ? grid.x(1) : grid.x(index == 0 ? 1 : 7)
                let size = Self.specSize(text, width: width)
                let lines = Self.wrap(text, size: size, width: width)
                // The lone Limit reference sits low, clear of the axis above it; the two Tell specs keep the higher line.
                let y = columns == 1 ? base + 38 - CGFloat(lines.count - 1) * (size + 4) : base
                rect(x, y - 8, 8, 8, tint)
                // Beside the spec, not above it, so nothing sits in the strip of rounds over the line.
                let indent: CGFloat = columns == 1 ? 20 : 40
                if columns == 1 {
                    label(name, theme, x: x + 20, base: y - 22, size: 9)
                } else {
                    label(name, theme, x: x + 20, base: y, size: 9, color: theme.ink, bold: true)
                }
                ForEach(lines.indices, id: \.self) { row in
                    cap(
                        lines[row], mono(size), size: size, color: theme.ink, x: x + indent, base: y + CGFloat(row) * (size + 4))
                }
            }
        }
    }

    private static func specSize(_ text: String, width: CGFloat) -> CGFloat {
        for size in [11, 10.5, 10, 9.5] as [CGFloat] where wrap(text, size: size, width: width).count <= 4 { return size }
        return 9
    }

    /// Greedy wrap of a mono string: after a space or comma where one is near the edge, else mid-word.
    static func wrap(_ text: String, size: CGFloat, width: CGFloat) -> [String] {
        let advance = textWidth("0", nsMono(size))
        let perLine = max(8, Int(width / advance))
        var lines: [String] = []
        var rest = Substring(text)
        while rest.count > perLine {
            let window = rest.prefix(perLine)
            let cut = window.lastIndex(where: { $0 == " " || $0 == "," || $0 == "(" })
            let end = (cut.map { window.distance(from: window.startIndex, to: $0) + 1 } ?? 0) > perLine / 2
                ? window.index(after: cut!) : window.endIndex
            lines.append(String(rest[rest.startIndex..<end]).trimmingCharacters(in: .whitespaces))
            rest = rest[end...].drop(while: { $0 == " " })
        }
        if !rest.isEmpty { lines.append(String(rest)) }
        return lines
    }
}

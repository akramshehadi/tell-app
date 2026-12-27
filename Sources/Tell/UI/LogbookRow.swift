import SwiftUI
import TellCore

/// One ruled row of the Logbook. The text sits on the grid, flush with the title above it, and nothing is drawn
/// outside the margins. The selected row is held between two ink rules, 2 pt thick, or 4 pt while the list has
/// the keyboard focus, and its text stays in full ink. A small vermilion square in the left margin marks it too. The rules are centred on the row's edges, so a selected row
/// is as tall as any other and the distance from rule to rule is the row's own height.
struct LogbookRow: View {
    static let height: CGFloat = 56
    /// The clear space between the spec column and the count after it.
    static let gap: CGFloat = 12
    /// The selected row's square sits in the left margin, this far from the text, so no text moves for it.
    static let markerSize: CGFloat = 7
    static let markerInset: CGFloat = 10
    /// How far the list's scroll view reaches into each margin so the square is not clipped.
    static let bleed: CGFloat = 24

    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let entry: LogEntry
    let row: LogText.Row
    let selected: Bool
    let showsRule: Bool
    let focused: Bool
    let select: () -> Void
    let open: () -> Void

    var body: some View {
        content
            .frame(width: page.grid.content, height: Self.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded(select))
            .simultaneousGesture(TapGesture(count: 2).onEnded(open))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(row.date), \(row.result), \(row.specA), \(row.specB), \(row.count)\(row.chance == "\u{2013}" ? "" : ", chance by guessing \(row.chance)")")
            .accessibilityValue(selected ? "Selected" : "")
            .accessibilityHint("Opens the result.")
            .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { select(); open() }
    }

    private var content: some View {
        let grid = page.grid
        let main = theme.ink
        let sub = selected ? theme.ink : theme.mute
        let x = { (column: Int) -> CGFloat in grid.x(column) - grid.margin }
        let marker: CGFloat = 16
        let specWidth = grid.w(5) - marker - Self.gap
        let (resultText, resultSize) = Self.fitBold(row.result, size: 16, avail: grid.w(3) - 8)
        // A date that does not fit one line breaks after the day instead of losing its middle.
        let dateWidth = grid.w(2) - 4
        let dateLines: [String] = {
            guard textWidth(row.date, nsMono(11)) > dateWidth, let comma = row.date.range(of: ", ") else { return [row.date] }
            return [String(row.date[..<comma.lowerBound]), String(row.date[comma.upperBound...])]
        }()
        let dateFit = fitLine(dateLines[0], size: 11, avail: dateWidth, floor: 9.5)
        let count = fitLine(row.count, size: 11, avail: grid.w(1) + 2 * Grid.gutter - 4)
        let specA = Self.fitSpec(row.specA, avail: specWidth)
        let specB = Self.fitSpec(row.specB, avail: specWidth)

        return ZStack(alignment: .topLeading) {
            if selected {
                let weight: CGFloat = focused ? 4 : 2
                rect(0, -weight / 2, grid.content, weight, theme.ink)
                rect(0, Self.height - weight / 2, grid.content, weight, theme.ink)
                rect(-Self.markerInset - Self.markerSize, (Self.height - Self.markerSize) / 2, Self.markerSize, Self.markerSize, theme.accent)
            } else if showsRule {
                rect(0, 0, grid.content, 1, theme.hair)
            }
            ForEach(dateLines.indices, id: \.self) { line in
                let fit = line == 0 ? dateFit : fitLine(dateLines[line], size: dateFit.size, avail: dateWidth, floor: 9.5)
                cap(fit.text, mono(fit.size), size: fit.size, color: sub, x: x(1), base: dateLines.count > 1 ? 25 + CGFloat(line) * 18 : 33)
            }
            cap(resultText, HN.f("Bold", resultSize), size: resultSize, color: main, x: x(3), base: 34, tracking: -0.2)
            cap("A", mono(specA.size, .medium), size: specA.size, color: sub, x: x(6), base: 25)
            cap(specA.text, mono(specA.size), size: specA.size, color: main, x: x(6) + marker, base: 25)
            cap("B", mono(specB.size, .medium), size: specB.size, color: sub, x: x(6), base: 43)
            cap(specB.text, mono(specB.size), size: specB.size, color: main, x: x(6) + marker, base: 43)
            cap(count.text, mono(count.size), size: count.size, color: main, x: x(11) - Grid.gutter, base: 33)
            cap(row.chance, mono(11, .medium), size: 11, color: main, x: x(12), base: 33, width: grid.w(1), trailing: true)
        }
    }

    /// A spec on one line: shrunk a little, then cut at its end, never in the middle.
    private static func fitSpec(_ text: String, avail: CGFloat) -> (text: String, size: CGFloat) {
        let size = fitMono(text, size: 10.5, avail: avail, floor: 9.5)
        return (tailTruncated(text, nsMono(size), to: avail), size)
    }

    /// The largest Bold, down to 11 pt, that fits. A result is never cut: the column is wide enough for every one.
    private static func fitBold(_ text: String, size: CGFloat, avail: CGFloat) -> (String, CGFloat) {
        var fitted = size
        while fitted > 11, hnWidth(text, "HelveticaNeue-Bold", fitted, tracking: -0.2) > avail { fitted -= 0.5 }
        return (text, fitted)
    }
}

import SwiftUI
import TellCore

/// One ruled row of the Logbook. Local x is page x minus the content margin plus 12, because a selected row
/// stands 12 pt wider than the table on each side.
struct LogbookRow: View {
    static let height: CGFloat = 56
    static let overhang: CGFloat = 12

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
            .frame(width: page.grid.content + 2 * Self.overhang, height: Self.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded(select))
            .simultaneousGesture(TapGesture(count: 2).onEnded(open))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(row.date), \(row.result), \(row.specA), \(row.specB), \(row.count)")
            .accessibilityValue(selected ? "Selected" : "")
            .accessibilityHint("Opens the result.")
            .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { select(); open() }
    }

    private var content: some View {
        let grid = page.grid
        let main = selected ? theme.bg : theme.ink
        let sub = selected ? theme.bg.opacity(0.78) : theme.mute
        let x = { (column: Int) -> CGFloat in grid.x(column) - grid.margin + Self.overhang }
        let spec = 3 * grid.pitch - 16
        let (resultText, resultSize) = Self.fitBold(row.result, size: 16, avail: grid.w(2) - 8)
        let date = fitLine(row.date, size: 11, avail: 2 * grid.pitch - 12, floor: 9.5)
        let count = fitLine(row.count, size: 11, avail: grid.pitch - 10)
        let specA = fitLine(row.specA, size: 10.5, avail: spec, floor: 9.5)
        let specB = fitLine(row.specB, size: 10.5, avail: spec, floor: 9.5)

        return ZStack(alignment: .topLeading) {
            if selected {
                rect(0, 0, grid.content + 2 * Self.overhang, Self.height, theme.ink)
                if focused {
                    Rectangle().strokeBorder(theme.accent, lineWidth: 2)
                        .frame(width: grid.content + 2 * Self.overhang + 8, height: Self.height + 8)
                        .offset(x: -4, y: -4).accessibilityHidden(true)
                }
            } else if showsRule {
                rect(Self.overhang, 0, grid.content, 1, theme.hair)
            }
            cap(date.text, mono(date.size), size: date.size, color: sub, x: x(1), base: 33)
            cap(resultText, HN.f("Bold", resultSize), size: resultSize, color: main, x: x(3), base: 34, tracking: -0.2)
            cap(specA.text, mono(specA.size), size: specA.size, color: main, x: x(5), base: 33)
            cap(specB.text, mono(specB.size), size: specB.size, color: main, x: x(8), base: 33)
            cap(count.text, mono(count.size), size: count.size, color: main, x: x(11), base: 33)
            cap(row.p, mono(11, .medium), size: 11, color: main, x: x(12), base: 33, width: grid.w(1), trailing: true)
        }
    }

    /// The largest Bold, down to 12.5 pt, that fits; then cut with an ellipsis.
    private static func fitBold(_ text: String, size: CGFloat, avail: CGFloat) -> (String, CGFloat) {
        var fitted = size
        while fitted > 12.5, hnWidth(text, "HelveticaNeue-Bold", fitted, tracking: -0.2) > avail { fitted -= 0.5 }
        guard hnWidth(text, "HelveticaNeue-Bold", fitted, tracking: -0.2) > avail else { return (text, fitted) }
        var kept = text
        while kept.count > 1, hnWidth(kept + "\u{2026}", "HelveticaNeue-Bold", fitted, tracking: -0.2) > avail { kept.removeLast() }
        return (kept + "\u{2026}", fitted)
    }
}

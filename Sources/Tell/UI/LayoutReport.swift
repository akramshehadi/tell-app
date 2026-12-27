import CoreGraphics
import Foundation

/// What `-TellSnapshot` writes beside the PNGs: for each snapshot the window it was drawn in, how much room the
/// placed content really needs, and every way the two disagree. A screen whose content runs off its window, or
/// whose text lands on other text, is named in `problems`.
enum LayoutReport {
    struct Entry {
        let name: String
        let size: CGSize
        let fittingWidth: CGFloat
        let fittingHeight: CGFloat
        let problems: [String]
    }

    /// `gridded` is false for the sheets and windows that do not sit on the page grid.
    static func entry(name: String, size: CGSize, gridded: Bool, marks: [Mark]) -> Entry {
        let widest = marks.map(\.rect.maxX).max() ?? 0, lowest = marks.map(\.rect.maxY).max() ?? 0
        let leftmost = marks.map(\.rect.minX).min() ?? 0
        var problems: [String] = []
        if lowest > size.height + 0.5 {
            problems.append("needs \(Int(lowest.rounded(.up))) pt of height, the window gives \(Int(size.height))")
        }
        if widest > size.width + 0.5 || leftmost < -0.5 {
            problems.append("needs \(Int((widest - min(leftmost, 0)).rounded(.up))) pt of width, the window gives \(Int(size.width))")
        }
        let grid = Grid(width: size.width)
        let texts = marks.filter { $0.text != nil }
        for mark in texts where gridded && (mark.rect.minX < grid.margin - 6 || mark.rect.maxX > grid.right + 6) {
            problems.append("text leaves the margins: \(label(mark))")
        }
        let cores = texts.map { ($0, $0.rect.insetBy(dx: 1, dy: 0)) }
        for first in cores.indices {
            for second in cores.indices where second > first {
                let a = cores[first], b = cores[second]
                guard a.1.intersects(b.1) else { continue }
                problems.append("text overlaps text: \(label(a.0)) over \(label(b.0))")
            }
        }
        if gridded { problems += displayProblems(marks.filter(\.display), grid: grid) }
        return Entry(name: name, size: size, fittingWidth: widest, fittingHeight: lowest, problems: problems)
    }

    /// The 2 pt rule under the Bench's spec row, the only full-width 2 pt shape on that screen.
    static func benchRuleY(marks: [Mark], size: CGSize) -> CGFloat? {
        let content = Grid(width: size.width).content
        return marks.first { $0.text == nil && abs($0.rect.height - 2) < 0.01 && abs($0.rect.width - content) < 0.5 }?.rect.minY
    }

    /// Switching the Bench between Blind and Limit must not move the rule: the specs, the choices and Begin hang
    /// from it. `rules` holds the rule's y by snapshot name; each Limit snapshot is held to its Blind partner.
    static func matchRules(_ rules: [String: CGFloat], pairs: [(blind: String, limit: String)], into entries: inout [Entry]) {
        for pair in pairs {
            guard let blind = rules[pair.blind], let limit = rules[pair.limit],
                let index = entries.firstIndex(where: { $0.name == pair.limit })
            else { continue }
            guard abs(blind - limit) > 0.01 else { continue }
            let old = entries[index]
            entries[index] = Entry(
                name: old.name, size: old.size, fittingWidth: old.fittingWidth, fittingHeight: old.fittingHeight,
                problems: old.problems + ["rule under the specs is at y \(limit), in Blind (\(pair.blind)) it is at \(blind)"])
        }
    }

    /// The display line of a screen starts at the shared cap line, is never set under the floor, and is never set
    /// smaller than the Logbook title unless its own width is what stops it.
    private static func displayProblems(_ marks: [Mark], grid: Grid) -> [String] {
        var problems: [String] = []
        for mark in marks {
            let size = mark.rect.height / DisplayLine.capRatio
            let top = mark.rect.minY - Page.titleBar
            if abs(top - DisplayLine.capTop) > 0.5 {
                problems.append("display line starts \(top) pt below the header, not \(DisplayLine.capTop): \(label(mark))")
            }
            if size < DisplayLine.floorSize - 0.5 { problems.append("display line is set at \(size) pt, under \(DisplayLine.floorSize): \(label(mark))") }
            if size < DisplayLine.titleSize - 0.5 && mark.rect.width < grid.content * 0.9 {
                problems.append("display line is set at \(size) pt, under the Logbook title's \(DisplayLine.titleSize), with width to spare: \(label(mark))")
            }
        }
        return problems
    }

    private static func label(_ mark: Mark) -> String {
        let words = mark.text ?? ""
        return "\"\(words.prefix(40))\" at \(Int(mark.rect.minX)),\(Int(mark.rect.minY))"
    }

    /// Writes the report and returns how many snapshots have a problem.
    @discardableResult
    static func write(_ entries: [Entry], to url: URL) -> Int {
        let rows: [[String: Any]] = entries.map {
            [
                "name": $0.name, "width": Int($0.size.width), "height": Int($0.size.height),
                "fittingWidth": Int($0.fittingWidth.rounded(.up)), "fittingHeight": Int($0.fittingHeight.rounded(.up)),
            ]
        }
        let broken = entries.filter { !$0.problems.isEmpty }
        let problems: [[String: Any]] = broken.map { ["name": $0.name, "problems": $0.problems] }
        let document: [String: Any] = ["snapshots": rows, "problems": problems]
        if let data = try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: url)
        }
        for entry in broken { print("PROBLEM", entry.name, entry.problems.joined(separator: " | ")) }
        return broken.count
    }
}

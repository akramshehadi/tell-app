import AppKit
import SwiftUI
import TellCore

/// One plot across the full width: A solid, B dashed, a vermilion bracket where they are furthest apart.
struct BenchPlot: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    /// Nil while that spec cannot be read: the frame and axes still draw, and a line says which curve is missing.
    let a: MotionSpec?
    let b: MotionSpec?
    let gap: Gap?
    let scale: ChartScale
    let layout: BenchLayout
    let mode: TestMode

    private var showsB: Bool { mode == .tell && b != nil }

    /// Why a curve is missing, in the legend row: one line, nothing when everything that should be drawn is.
    private var missingNote: String? {
        if a == nil && (mode == .limit || b == nil) { return "Curves appear here once a spec can be read." }
        if a == nil { return "A is drawn once it can be read." }
        if mode == .tell && b == nil { return "B is drawn once it can be read." }
        return nil
    }

    var body: some View {
        let grid = page.grid
        let yT = layout.plotTop, yB = layout.plotBottom
        let x0 = grid.margin, x1 = grid.right
        let X: (Double) -> CGFloat = { t in x0 + CGFloat(t / scale.tMax) * (x1 - x0) }
        let Y: (Double) -> CGFloat = { p in yB - CGFloat((p - scale.pMin) / (scale.pMax - scale.pMin)) * (yB - yT) }
        let gapLabel = placeGapLabel(X: X, Y: Y)
        Surface {
            rect(grid.margin, layout.ruleTop, grid.content, 1, theme.ink)
            label(mode == .tell ? "Both motions" : "This motion", theme, x: grid.x(1), base: layout.ruleTop + 22, size: 10, color: theme.ink, bold: true)
            label("Progress against time", theme, x: grid.x(3), base: layout.ruleTop + 22, size: 10)
            legend(grid, headerNote: headerNote(gapLabel))
            canvas { context, _ in
                for tick in scale.ticks {
                    let x = X(tick)
                    context.stroke(seg(x, yT, x, yB), with: .color(theme.hair), lineWidth: 1)
                    context.stroke(seg(x, yB, x, yB + 5), with: .color(theme.ink), lineWidth: 1)
                }
                for level in [1.0] + (scale.pMin < 0 ? [0.0] : []) {
                    context.stroke(
                        seg(x0, Y(level), x1, Y(level)), with: .color(theme.faint), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                }
                context.stroke(seg(x0, yB, x1, yB), with: .color(theme.ink), lineWidth: 1)
                func curve(_ spec: MotionSpec) -> Path {
                    var path = Path()
                    let steps = ChartScale.samples
                    for step in 0...steps {
                        let t = scale.tMax * Double(step) / Double(steps)
                        let point = CGPoint(x: X(t), y: Y(spec.progress(at: t)))
                        if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    return path
                }
                if showsB, let b {
                    context.stroke(
                        curve(b), with: .color(theme.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round, dash: [7, 5]))
                }
                if let a {
                    context.stroke(curve(a), with: .color(theme.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                }
                if showsB, let a, let b, let gap, gap.time <= scale.tMax {
                    let gx = X(gap.time)
                    let ya = Y(a.progress(at: gap.time)), yb = Y(b.progress(at: gap.time))
                    context.stroke(
                        seg(gx, min(ya, yb) + 1, gx, yB), with: .color(theme.accent), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    var bracket = seg(gx, ya, gx, yb)
                    bracket.addPath(seg(gx - 6, ya, gx + 6, ya))
                    bracket.addPath(seg(gx - 6, yb, gx + 6, yb))
                    context.stroke(bracket, with: .color(theme.accent), lineWidth: 2)
                }
            }
            ticks(scale: scale, X: X, Y: Y)
            if let gapLabel, let box = gapLabel.box {
                // The label stands on a patch of paper, so a gridline that the placement cannot know of never reads through it.
                rect(box.x - 3, box.y - 2, box.width + 6, box.height + 4, theme.bg)
                cap(
                    gapLabel.words, HN.n("Bold", Self.gapLabelSize), size: Self.gapLabelSize, color: theme.accent, x: box.x,
                    base: box.y + Self.gapLabelSize * 0.714
                ).accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    private static let gapLabelSize: CGFloat = 12

    /// The "Furthest apart" sentence and the box it stands in on the plot, nil when it has none and is said on the
    /// header line. Nil itself when there is no gap to speak of.
    private struct GapLabel {
        let words: String
        let box: GapLabelPlacement.Box?
    }

    private func placeGapLabel(X: (Double) -> CGFloat, Y: (Double) -> CGFloat) -> GapLabel? {
        guard showsB, let a, let b, let gap, gap.time <= scale.tMax else { return nil }
        let words = String(format: "Furthest apart: %.1f%% of the travel at %d ms", gap.maxDifference * 100, Int((gap.time * 1000).rounded()))
        let grid = page.grid
        let size = Self.gapLabelSize
        let width = textWidth(words, NSFont(name: "HelveticaNeue-Bold", size: size) ?? .boldSystemFont(ofSize: size)).rounded(.up) + 2
        let ya = Y(a.progress(at: gap.time)), yb = Y(b.progress(at: gap.time))
        let plot = GapLabelPlacement.Box(
            x: Double(grid.margin), y: Double(layout.plotTop), width: Double(grid.content), height: Double(layout.plotBottom - layout.plotTop))
        func line(_ spec: MotionSpec) -> [(x: Double, y: Double)] {
            (0...ChartScale.samples).map { step in
                let t = scale.tMax * Double(step) / Double(ChartScale.samples)
                return (Double(X(t)), Double(Y(spec.progress(at: t))))
            }
        }
        let levels = [Y(1)] + (scale.pMin < 0 ? [Y(0)] : []) + [layout.plotBottom]
        let mono = nsMono(9.5)
        let capHeight = 9.5 * 0.714
        var labels = [GapLabelPlacement.Box(
            x: Double(grid.margin + 4), y: Double(Y(1) - 6 - capHeight), width: Double(textWidth("1.0", mono)), height: Double(capHeight))]
        if scale.pMin < 0 {
            let zero = textWidth("0", mono)
            labels.append(GapLabelPlacement.Box(
                x: Double(grid.right - zero), y: Double(Y(0) - 6 - capHeight), width: Double(zero), height: Double(capHeight)))
        }
        let box = GapLabelPlacement.place(
            size: (Double(width), Double(size * 0.714 + size * 0.22)), plot: plot, dropX: Double(X(gap.time)),
            gapTop: Double(min(ya, yb)), gapBottom: Double(max(ya, yb)), levels: levels.map(Double.init), avoiding: labels,
            curves: [line(a), line(b)])
        return GapLabel(words: words, box: box)
    }

    /// What the header line says: why a curve is missing, or the gap sentence when the plot has no clear ground for it.
    private func headerNote(_ gapLabel: GapLabel?) -> (text: String, color: Color, isGap: Bool)? {
        if let missingNote { return (missingNote, theme.mute, false) }
        if let gapLabel, gapLabel.box == nil { return (gapLabel.words, theme.accent, true) }
        return nil
    }

    private func legend(_ grid: Grid, headerNote: (text: String, color: Color, isGap: Bool)?) -> some View {
        let y = layout.ruleTop + 18
        return Surface {
            canvas { context, _ in
                context.stroke(seg(grid.right - 149, y, grid.right - 113, y), with: .color(a == nil ? theme.faint : theme.ink), lineWidth: 2)
                if mode == .tell {
                    context.stroke(
                        seg(grid.right - 53, y, grid.right - 17, y), with: .color(showsB ? theme.ink : theme.faint),
                        style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                }
            }
            if let headerNote {
                let width = headerNoteWidth(grid)
                if headerNote.isGap {
                    let size = stride(from: Self.gapLabelSize, through: 10, by: -0.5).first {
                        hnWidth(headerNote.text, "HelveticaNeue-Bold", $0) <= width
                    } ?? 10
                    let font = NSFont(name: "HelveticaNeue-Bold", size: size) ?? .boldSystemFont(ofSize: size)
                    cap(
                        tailTruncated(headerNote.text, font, to: width), HN.n("Bold", size), size: size, color: headerNote.color,
                        x: grid.right - 149 - 24 - width, base: layout.ruleTop + 22, width: width, trailing: true)
                    .accessibilityHidden(true)
                } else {
                    let size = fitMono(headerNote.text, size: 10.5, avail: width, floor: 9.5)
                    cap(
                        headerNote.text, mono(size), size: size, color: headerNote.color, x: grid.right - 149 - 24 - width,
                        base: layout.ruleTop + 22, width: width, trailing: true)
                    .accessibilityHidden(true)
                }
            }
            label("A", theme, x: grid.right - 105, base: layout.ruleTop + 22, size: 10, color: a == nil ? theme.mute : theme.ink, bold: true)
            if mode == .tell {
                label("B", theme, x: grid.right - 9, base: layout.ruleTop + 22, size: 10, color: showsB ? theme.ink : theme.mute, bold: true)
            }
        }
    }

    /// From the end of the "Progress against time" label to the legend.
    private func headerNoteWidth(_ grid: Grid) -> CGFloat {
        let title = hnWidth("PROGRESS AGAINST TIME", "HelveticaNeue-Medium", 10, tracking: 1.6)
        return grid.right - 149 - 24 - (grid.x(3) + title + 24)
    }

    private func ticks(scale: ChartScale, X: @escaping (Double) -> CGFloat, Y: @escaping (Double) -> CGFloat) -> some View {
        let base = layout.plotBottom + 20
        return Surface {
            ForEach(scale.ticks.indices, id: \.self) { index in
                let x = X(scale.ticks[index])
                let text = scale.label(forTick: index)
                if index == 0 {
                    cap(text, mono(9.5), size: 9.5, color: theme.mute, x: x, base: base)
                } else if index == scale.ticks.count - 1 {
                    // The axis now ends on this tick, so its label ends there too instead of running past the margin.
                    cap(text, mono(9.5), size: 9.5, color: theme.mute, x: x - 60, base: base, width: 60, trailing: true)
                } else {
                    cap(text, mono(9.5), size: 9.5, color: theme.mute, x: x - 30, base: base, width: 60, centered: true)
                }
            }
            // At the left, where every curve starts at 0 and none has yet reached 1.0, so no line can run through them.
            cap("1.0", mono(9.5), size: 9.5, color: theme.mute, x: page.grid.margin + 4, base: Y(1) - 6)
            // The 0 line is only drawn when a curve dips below it, and every curve ends at 1.0, so its label sits at the right.
            if scale.pMin < 0 {
                cap("0", mono(9.5), size: 9.5, color: theme.mute, x: page.grid.right - 40, base: Y(0) - 6, width: 40, trailing: true)
            }
        }
        .accessibilityHidden(true)
    }

    private var description: String {
        guard a != nil || b != nil else { return "Progress against time. No spec can be read yet, so no curve is drawn." }
        guard showsB, a != nil, let gap else {
            return mode == .tell ? "Progress of the readable motion against time. The other is drawn once it can be read."
                : "Progress of the first motion against time."
        }
        return String(
            format: "Progress of both motions against time. Furthest apart at %d milliseconds, %.1f percent of the travel.",
            Int((gap.time * 1000).rounded()), gap.maxDifference * 100)
    }
}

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
        Surface {
            rect(grid.margin, layout.ruleTop, grid.content, 1, theme.ink)
            label(mode == .tell ? "Both motions" : "This motion", theme, x: grid.x(1), base: layout.ruleTop + 22, size: 10, color: theme.ink, bold: true)
            label("Progress against time", theme, x: grid.x(3), base: layout.ruleTop + 22, size: 10)
            legend(grid)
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
            if showsB, let a, let b, let gap, gap.time <= scale.tMax { gapLabel(gap, a, b, X: X, Y: Y) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    /// "Furthest apart" goes in the nearest open ground to the bracket: clear of both curves, the 1.0 and 0 lines, the
    /// bracket's own drop line and the axis labels, so it never needs a ground of its own knocked out of the chart.
    private func gapLabel(
        _ gap: Gap, _ a: MotionSpec, _ b: MotionSpec, X: (Double) -> CGFloat, Y: (Double) -> CGFloat
    ) -> some View {
        let words = String(format: "Furthest apart: %.1f%% of the travel at %d ms", gap.maxDifference * 100, Int((gap.time * 1000).rounded()))
        let gx = X(gap.time)
        let ya = Y(a.progress(at: gap.time)), yb = Y(b.progress(at: gap.time))
        let grid = page.grid
        var obstacles: [CGRect] = [
            CGRect(x: gx - 8, y: min(ya, yb) - 4, width: 16, height: layout.plotBottom - min(ya, yb) + 4),
            CGRect(x: grid.margin, y: Y(1) - 18, width: 30, height: 24),
        ]
        if scale.pMin < 0 { obstacles.append(CGRect(x: grid.right - 40, y: Y(0) - 18, width: 40, height: 24)) }
        let lines = [Y(1)] + (scale.pMin < 0 ? [Y(0)] : [])
        let plot = CGRect(x: grid.margin, y: layout.plotTop, width: grid.content, height: layout.plotBottom - layout.plotTop)
        let curves = [a, b].map { spec in
            (0...ChartScale.samples).map { step -> CGPoint in
                let t = scale.tMax * Double(step) / Double(ChartScale.samples)
                return CGPoint(x: X(t), y: Y(spec.progress(at: t)))
            }
        }
        let placed = GapLabelPlacer.place(
            words: words, plot: plot, curves: curves, obstacles: obstacles, lines: lines, target: CGPoint(x: gx, y: (ya + yb) / 2))
        return cap(words, HN.n("Bold", placed.size), size: placed.size, color: theme.accent, x: placed.origin.x, base: placed.base)
            .accessibilityHidden(true)
    }

    private func legend(_ grid: Grid) -> some View {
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
            if let missingNote {
                cap(
                    missingNote, mono(10.5), size: 10.5, color: theme.mute, x: grid.right - 149 - 24 - 300,
                    base: layout.ruleTop + 22, width: 300, trailing: true)
                .accessibilityHidden(true)
            }
            label("A", theme, x: grid.right - 105, base: layout.ruleTop + 22, size: 10, color: a == nil ? theme.mute : theme.ink, bold: true)
            if mode == .tell {
                label("B", theme, x: grid.right - 9, base: layout.ruleTop + 22, size: 10, color: showsB ? theme.ink : theme.mute, bold: true)
            }
        }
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

/// Finds where a label can sit on the chart without touching a curve: the free spot nearest the bracket, found on a
/// coarse occupancy grid of everything the label must stay off.
enum GapLabelPlacer {
    private static let cell: CGFloat = 4
    /// Cells of clearance around a curve, a line or an obstacle.
    private static let clearance = 1

    struct Placement { let origin: CGPoint; let base: CGFloat; let size: CGFloat }

    static func place(
        words: String, plot: CGRect, curves: [[CGPoint]], obstacles: [CGRect], lines: [CGFloat], target: CGPoint
    ) -> Placement {
        let columns = Int(plot.width / cell) + 1, rows = Int(plot.height / cell) + 1
        var taken = [Bool](repeating: false, count: columns * rows)
        func mark(_ point: CGPoint) {
            let column = Int((point.x - plot.minX) / cell), row = Int((point.y - plot.minY) / cell)
            for dy in -clearance...clearance {
                for dx in -clearance...clearance {
                    let c = column + dx, r = row + dy
                    if (0..<columns).contains(c), (0..<rows).contains(r) { taken[r * columns + c] = true }
                }
            }
        }
        for curve in curves {
            for index in curve.indices {
                guard index > 0 else { mark(curve[0]); continue }
                let from = curve[index - 1], to = curve[index]
                let steps = max(1, Int((hypot(to.x - from.x, to.y - from.y) / 2).rounded(.up)))
                for step in 0...steps {
                    let f = CGFloat(step) / CGFloat(steps)
                    mark(CGPoint(x: from.x + (to.x - from.x) * f, y: from.y + (to.y - from.y) * f))
                }
            }
        }
        for line in lines {
            var x = plot.minX
            while x <= plot.maxX { mark(CGPoint(x: x, y: line)); x += cell }
        }
        for rect in obstacles {
            var y = rect.minY
            while y <= rect.maxY {
                var x = rect.minX
                while x <= rect.maxX { mark(CGPoint(x: x, y: y)); x += cell }
                y += cell
            }
        }
        func free(_ box: CGRect) -> Bool {
            guard plot.insetBy(dx: 2, dy: 2).contains(box) else { return false }
            let c0 = Int((box.minX - plot.minX) / cell), c1 = Int((box.maxX - plot.minX) / cell)
            let r0 = Int((box.minY - plot.minY) / cell), r1 = Int((box.maxY - plot.minY) / cell)
            for r in r0...r1 {
                for c in c0...c1 where taken[r * columns + c] { return false }
            }
            return true
        }
        var best: (cost: CGFloat, box: CGRect, size: CGFloat)?
        for size in [13.0, 12.0, 11.0] as [CGFloat] {
            let width = textWidth(words, NSFont(name: "HelveticaNeue-Bold", size: size) ?? .boldSystemFont(ofSize: size))
            let capHeight = size * 0.714, descent = size * 0.25
            var y = plot.minY + 4
            while y + capHeight + descent <= plot.maxY - 2 {
                var x = plot.minX + 2
                while x + width <= plot.maxX - 2 {
                    let box = CGRect(x: x, y: y, width: width, height: capHeight + descent)
                    if free(box) {
                        let cost = abs(box.midX - target.x) + abs(box.midY - target.y) * 1.5
                        if best == nil || cost < best!.cost { best = (cost, box, size) }
                    }
                    x += 6
                }
                y += 4
            }
            if best != nil { break }
        }
        guard let best else {
            // Nowhere is clear: above the plot's top edge, where nothing is ever drawn.
            let size: CGFloat = 11
            return Placement(origin: CGPoint(x: plot.minX, y: plot.minY - 6), base: plot.minY - 6, size: size)
        }
        return Placement(
            origin: best.box.origin, base: best.box.minY + best.size * 0.714, size: best.size)
    }
}

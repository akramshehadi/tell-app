import AppKit
import SwiftUI
import TellCore

/// One plot across the full width: A solid, B dashed, a vermilion bracket where they are furthest apart.
struct BenchPlot: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let a: MotionSpec
    let b: MotionSpec?
    let gap: Gap?
    let scale: ChartScale
    let layout: BenchLayout
    let mode: TestMode

    private var showsB: Bool { mode == .tell && b != nil }
    private var waiting: Bool { mode == .tell && b == nil }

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
                context.stroke(curve(a), with: .color(theme.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                if showsB, let b, let gap, gap.time <= scale.tMax {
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
            if showsB, let gap, b != nil, gap.time <= scale.tMax {
                let words = String(format: "Furthest apart: %.1f%% of the travel at %d ms", gap.maxDifference * 100, Int((gap.time * 1000).rounded()))
                let width = textWidth(words, NSFont(name: "HelveticaNeue-Bold", size: 13) ?? .boldSystemFont(ofSize: 13))
                let gx = X(gap.time)
                // Beside the bracket, on the side that has room, with the ground knocked out so no gridline runs through it.
                let onRight = gx + 14 + width + 6 <= page.grid.right
                let x = onRight ? gx + 14 : gx - 14 - width
                rect(x - 5, yB - 34 - 13, width + 10, 20, theme.bg)
                cap(words, HN.n("Bold", 13), size: 13, color: theme.accent, x: x, base: yB - 34)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    private func legend(_ grid: Grid) -> some View {
        let y = layout.ruleTop + 18
        return Surface {
            canvas { context, _ in
                context.stroke(seg(grid.right - 149, y, grid.right - 113, y), with: .color(theme.ink), lineWidth: 2)
                context.stroke(
                    seg(grid.right - 53, y, grid.right - 17, y), with: .color(showsB ? theme.ink : theme.faint),
                    style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
            }
            if waiting {
                cap(
                    "B is drawn once it can be read.", mono(10.5), size: 10.5, color: theme.mute, x: grid.right - 149 - 24 - 300,
                    base: layout.ruleTop + 22, width: 300, trailing: true)
                .accessibilityHidden(true)
            }
            label("A", theme, x: grid.right - 105, base: layout.ruleTop + 22, size: 10, color: theme.ink, bold: true)
            label("B", theme, x: grid.right - 9, base: layout.ruleTop + 22, size: 10, color: showsB ? theme.ink : theme.mute, bold: true)
        }
    }

    private func ticks(scale: ChartScale, X: @escaping (Double) -> CGFloat, Y: @escaping (Double) -> CGFloat) -> some View {
        let base = layout.plotBottom + 20
        let right = page.grid.right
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
            cap("1.0", mono(9.5), size: 9.5, color: theme.mute, x: right - 40, base: Y(1) - 6, width: 40, trailing: true)
            if scale.pMin < 0 {
                cap("0", mono(9.5), size: 9.5, color: theme.mute, x: right - 40, base: Y(0) - 6, width: 40, trailing: true)
            }
        }
        .accessibilityHidden(true)
    }

    private var description: String {
        guard showsB, let gap else { return "Progress of the first motion against time." }
        return String(
            format: "Progress of both motions against time. Furthest apart at %d milliseconds, %.1f percent of the travel.",
            Int((gap.time * 1000).rounded()), gap.maxDifference * 100)
    }
}

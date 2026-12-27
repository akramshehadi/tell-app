import SwiftUI
import TellCore

/// The staircase of a Limit test: the delta of every round on a log scale, the turns, and the threshold.
/// `progress` is how much of the step line is drawn (0...1); `threshold` is 0...1 for the vermilion line.
struct StaircasePlot: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let result: LimitResult
    let summary: LimitSummary
    let layout: LimitLayout
    var progress: CGFloat = 1
    var threshold: CGFloat = 1

    private var hasHistory: Bool { !result.deltas.isEmpty }
    /// Only a measured threshold has a line: at either bound there is nothing found to mark.
    private var showsThreshold: Bool { summary.outcome == .measured }
    /// A turn is only drawn for a round that is on the plot, so the legend names turns only when there are some.
    private var hasTurns: Bool { result.reversalRounds.contains { $0 < result.deltas.count } }

    /// A gridline this close to the threshold line is left out, with its figure, so the two never read as one.
    private func crowdsThreshold(_ y: CGFloat, _ thresholdY: CGFloat) -> Bool {
        showsThreshold && abs(y - thresholdY) <= 20
    }

    /// Clear space kept between the plot's frame and the highest and lowest level, over the scale's own half step, so a run
    /// at the ceiling does not touch the top of the plot and one at the floor does not run into the axis.
    static let headroom: CGFloat = 8

    /// A gridline a step of the run sits on is not stroked, so the step does not read as part of the grid.
    private func underStep(_ value: Double) -> Bool {
        result.deltas.contains { abs($0 - value) <= value * 1e-9 }
    }

    var body: some View {
        let grid = page.grid
        let scale = StaircaseScale(deltas: result.deltas, threshold: result.threshold)
        let px0 = grid.x(2), px1 = grid.right
        let yT = layout.plotTop, yB = layout.plotBottom
        let n = max(result.deltas.count, 1)
        let step = (px1 - px0) / CGFloat(n)
        let y: (Double) -> CGFloat = { yB - Self.headroom - CGFloat(scale.position($0)) * (yB - yT - 2 * Self.headroom) }
        let thresholdY = y(result.threshold)
        let labelled = Set(StaircaseScale.labelledRounds(count: result.deltas.count))
        let reach = px0 + progress * (px1 - px0)

        Surface {
            label("Staircase", theme, x: grid.x(1), base: layout.labelBase, size: 9.5, color: theme.ink, bold: true)
            label("Size of the change each round, in %", theme, x: grid.x(3), base: layout.labelBase, size: 9.5)
            legend(right: px1)

            canvas { ctx, _ in
                for value in scale.gridlines where !crowdsThreshold(y(value), thresholdY) && !underStep(value) {
                    ctx.stroke(seg(grid.margin + 60, y(value), px1, y(value)), with: .color(theme.hair), lineWidth: 1)
                }
                ctx.stroke(seg(px0, yB, px1, yB), with: .color(theme.ink), lineWidth: 1)
                if hasHistory {
                    // A tick under the middle of each round's step; the long ones are the rounds that carry a number.
                    for r in 0..<n {
                        let x = px0 + (CGFloat(r) + 0.5) * step
                        ctx.stroke(seg(x, yB, x, yB + (labelled.contains(r + 1) ? 8 : 4)), with: .color(theme.ink), lineWidth: 1)
                    }
                    var line = Path()
                    for r in 0..<n {
                        let xl = px0 + CGFloat(r) * step, xr = xl + step
                        let level = y(result.deltas[r])
                        if r == 0 { line.move(to: CGPoint(x: xl, y: level)) } else { line.addLine(to: CGPoint(x: xl, y: level)) }
                        line.addLine(to: CGPoint(x: xr, y: level))
                    }
                    var drawn = ctx
                    drawn.clip(to: Path(CGRect(x: px0 - 2, y: 0, width: reach - px0 + 2, height: yB + 20)))
                    drawn.stroke(line, with: .color(theme.ink), style: StrokeStyle(lineWidth: 2, lineJoin: .miter))
                    for r in result.reversalRounds where r < n {
                        let c = CGPoint(x: px0 + (CGFloat(r) + 0.5) * step, y: y(result.deltas[r]))
                        guard c.x <= reach else { continue }
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14)), with: .color(theme.bg))
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4.5, y: c.y - 4.5, width: 9, height: 9)), with: .color(theme.ink))
                    }
                }
                if showsThreshold && threshold > 0 {
                    ctx.stroke(
                        seg(px0, thresholdY, px0 + (px1 - px0) * threshold, thresholdY), with: .color(theme.accent), lineWidth: 2)
                }
            }

            ForEach(scale.gridlines, id: \.self) { value in
                if !crowdsThreshold(y(value), thresholdY) {
                    cap(
                        Self.percent(value), mono(9.5), size: 9.5, color: theme.mute, x: grid.x(1), base: y(value) + 3.4,
                        width: 48, trailing: true)
                }
            }
            if showsThreshold {
                cap(
                    summary.thresholdValue, mono(9.5, .bold), size: 9.5, color: theme.accent, x: grid.x(1),
                    base: thresholdY + 3.4, width: 48, trailing: true
                ).opacity(threshold >= 1 ? 1 : 0)
            }
            if hasHistory {
                ForEach(result.deltas.indices, id: \.self) { r in
                    if labelled.contains(r + 1) {
                        cap(
                            "\(r + 1)", mono(9), size: 9, color: theme.mute, x: px0 + (CGFloat(r) + 0.5) * step - 15,
                            base: layout.tickBase, width: 30, centered: true)
                    }
                }
                label("Round", theme, x: grid.x(1), base: layout.tickBase, size: 9)
            } else {
                cap(
                    "The steps of this test were not kept.", HN.f("Regular", 13), size: 13, color: theme.mute, x: px0,
                    base: (yT + yB) / 2, width: px1 - px0, centered: true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LimitText.staircaseDescription(result, summary: summary))
    }

    /// `5`, `20`, `0.5`: a gridline fraction as a percent without trailing zeros.
    static func percent(_ fraction: Double) -> String {
        let value = fraction * 100
        return value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    private func legend(right: CGFloat) -> some View {
        let base = layout.labelBase
        let thresholdWidth: CGFloat = 80
        let thresholdX = right - thresholdWidth
        let turnX = showsThreshold ? thresholdX - 36 - 24 - 56 : right - 48
        return Surface {
            if hasTurns {
                canvas { ctx, _ in
                    ctx.fill(Path(ellipseIn: CGRect(x: turnX, y: base - 9, width: 9, height: 9)), with: .color(theme.ink))
                }
                label("Turn", theme, x: turnX + 18, base: base, size: 9.5)
            }
            if showsThreshold {
                canvas { ctx, _ in
                    ctx.stroke(seg(thresholdX - 46, base - 4, thresholdX - 10, base - 4), with: .color(theme.accent), lineWidth: 2)
                }
                label("Threshold", theme, x: thresholdX, base: base, size: 9.5, color: theme.accent, bold: true)
            }
        }
    }
}

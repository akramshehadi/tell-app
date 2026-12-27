import Foundation

/// The axes of the Bench chart: time long enough for the slower motion to settle, progress tall enough for every
/// overshoot and undershoot, so no curve leaves the plot.
public struct ChartScale: Equatable, Sendable {
    /// Points per curve. The drawn line and the extremes that size the axis come from the same samples.
    public static let samples = 240

    /// Seconds between gridlines, from fine to coarse. The step is the finest that keeps a short row of ticks.
    private static let steps: [Double] = [0.01, 0.02, 0.05, 0.1, 0.2, 0.5, 1, 2, 5]
    private static let longestRow = 7
    /// Room above 1.0 for its label and a line's width, which also keeps the old look for motions that never overshoot.
    private static let headroom = 1.14
    private static let margin = 0.08

    /// The time axis of a chart with nothing to draw yet, long enough to look like a real one.
    private static let emptyWindow = 0.3

    public let tMax: Double
    public let tickStep: Double
    public let pMin: Double
    public let pMax: Double

    /// Either is nil when that spec cannot be read yet; with neither the axes are a default window.
    public init(a: MotionSpec?, b: MotionSpec?) {
        let specs = (a.map { [$0] } ?? []) + (b.map { [$0] } ?? [])
        let settle = specs.map(\.settlingDuration).max() ?? 0
        // A little past the settle so the curve is seen arriving rather than cut off.
        let wanted = specs.isEmpty ? Self.emptyWindow : max(settle * 1.04, 0.05)
        let step = Self.steps.first { wanted / $0 <= Double(Self.longestRow) } ?? Self.steps[Self.steps.count - 1]
        tickStep = step
        tMax = (wanted / step - 1e-9).rounded(.up) * step

        var low = 0.0, high = 1.0
        for spec in specs {
            for k in 0...(Self.samples * 2) {
                let value = spec.progress(at: tMax * Double(k) / Double(Self.samples * 2))
                low = min(low, value)
                high = max(high, value)
            }
            high = max(high, 1 + spec.peakOvershoot)
        }
        pMax = max(Self.headroom, high + Self.margin)
        pMin = low < -0.001 ? low - Self.margin : 0
    }

    /// 0, then every step up to and including `tMax`.
    public var ticks: [Double] {
        let count = Int((tMax / tickStep).rounded())
        return (0...count).map { Double($0) * tickStep }
    }

    /// Milliseconds up to a step of half a second, seconds from there. The last tick carries the unit.
    public func label(forTick index: Int) -> String {
        let tick = ticks[index]
        let seconds = tickStep >= 0.5
        let number = seconds ? Format.trimmed(tick, 1) : String(Int((tick * 1000).rounded()))
        guard index == ticks.count - 1 else { return number }
        return number + (seconds ? " s" : " ms")
    }
}

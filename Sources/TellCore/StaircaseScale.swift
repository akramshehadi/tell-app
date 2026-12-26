import Foundation

/// The log scale behind the staircase plot: which deltas bound it, where the gridlines fall and which rounds
/// get a number. Deltas are fractions (0.09 is 9%). The domain reaches half a staircase step past the round
/// fractions that bound the data, so the first and last steps are never drawn on the frame.
public struct StaircaseScale: Equatable, Sendable {
    private static let niceFractions = [0.005, 0.01, 0.02, 0.05, 0.1, 0.2, 0.5, 1.0]

    /// The staircase's usual step, which the padding is half of.
    private static let step = 1.2

    public let lower: Double
    public let upper: Double
    /// Round fractions within the domain, each a place to draw a line and a number.
    public let gridlines: [Double]

    public init(deltas: [Double], threshold: Double) {
        let values = (deltas + [threshold]).filter { $0.isFinite && $0 > 0 }
        let low = values.min() ?? 0.05
        let high = values.max() ?? 0.05
        let nice = Self.niceFractions
        var lowerIndex = nice.lastIndex { $0 <= low * (1 + 1e-9) } ?? 0
        var upperIndex = nice.firstIndex { $0 >= high * (1 - 1e-9) } ?? nice.count - 1
        if lowerIndex == upperIndex {
            if upperIndex < nice.count - 1 { upperIndex += 1 } else { lowerIndex -= 1 }
        }
        lower = nice[lowerIndex] / Self.step.squareRoot()
        upper = nice[upperIndex] * Self.step.squareRoot()
        gridlines = Array(nice[lowerIndex...upperIndex])
    }

    /// 0 at the bottom of the plot and 1 at the top.
    public func position(_ delta: Double) -> Double {
        let value = min(max(delta, lower), upper)
        return log(value / lower) / log(upper / lower)
    }

    /// The rounds that carry a number under the plot: the first, then every fifth, so 1, 5, 10, 15 and on.
    public static func labelledRounds(count: Int) -> [Int] {
        guard count > 0 else { return [] }
        return (1...count).filter { $0 == 1 || $0 % 5 == 0 }
    }
}

import Foundation

/// The log scale behind the staircase plot: which deltas bound it, where the gridlines fall and which rounds
/// get a number. Deltas are fractions (0.09 is 9%).
public struct StaircaseScale: Equatable, Sendable {
    private static let niceFractions = [0.005, 0.01, 0.02, 0.05, 0.1, 0.2, 0.5, 1.0]

    public let lower: Double
    public let upper: Double
    /// Round fractions from `lower` to `upper`, each a place to draw a line and a number.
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
        lower = nice[lowerIndex]
        upper = nice[upperIndex]
        gridlines = Array(nice[lowerIndex...upperIndex])
    }

    /// 0 at the bottom of the plot and 1 at the top.
    public func position(_ delta: Double) -> Double {
        let value = min(max(delta, lower), upper)
        return log(value / lower) / log(upper / lower)
    }

    /// The rounds that carry a number under the plot: all of them up to 20, then fewer so they stay apart.
    public static func labelledRounds(count: Int) -> [Int] {
        guard count > 0 else { return [] }
        let step = max(1, Int((Double(count) / 20).rounded(.up)))
        return (1...count).filter { $0 == 1 || $0 % step == 0 }
    }
}

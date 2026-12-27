import Foundation

public enum Stats {
    /// P(X >= correct) for X ~ Binomial(n, 0.5).
    public static func binomialTail(correct: Int, of n: Int) -> Double {
        if correct <= 0 { return 1 }
        if correct > n { return 0 }
        if n <= 60 {
            // Exact: every count fits in 64 bits and 2^n is a power of two.
            var choose: UInt64 = 1
            var sum: UInt64 = 0
            for i in 0...n {
                if i > 0 { choose = choose * UInt64(n - i + 1) / UInt64(i) }
                if i >= correct { sum += choose }
            }
            return Double(sum) / Double(UInt64(1) << UInt64(n))
        }
        let logTotal = Double(n) * log(2.0)
        var sum = 0.0
        for k in correct...n {
            sum += exp(lgamma(Double(n + 1)) - lgamma(Double(k + 1)) - lgamma(Double(n - k + 1)) - logTotal)
        }
        return min(sum, 1)
    }

    /// P(X <= correct) for X ~ Binomial(n, 0.5): the chance of guessing this badly or worse.
    public static func binomialLowerTail(correct: Int, of n: Int) -> Double {
        if correct < 0 { return 0 }
        return binomialTail(correct: n - correct, of: n)
    }

    public static func formatP(_ p: Double) -> String {
        let value = p.isFinite ? min(max(p, 0), 1) : 1
        if value < 0.001 { return "< 0.001" }
        return Format.fixed(value, 3)
    }
}

extension Stats {
    /// The p-value as the chance of doing this well by guessing: `0.3%`, `39%`, `under 0.1%`.
    public static func chancePercent(_ p: Double) -> String {
        let percent = (p.isFinite ? min(max(p, 0), 1) : 1) * 100
        if percent < 0.1 { return "under 0.1%" }
        return Format.percent(percent)
    }
}

public enum Verdict: String, Codable, Sendable {
    case canTell, tooClose, guessing

    /// canTell: p <= 0.05. guessing: p > 0.20. tooClose: otherwise.
    public init(pValue: Double) {
        if pValue <= 0.05 {
            self = .canTell
        } else if pValue > 0.20 {
            self = .guessing
        } else {
            self = .tooClose
        }
    }
}

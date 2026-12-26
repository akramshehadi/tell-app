import Foundation

/// Plain-text summaries for Copy Result. `a`, `b` and `referenceText` are what the person typed.
public enum ResultText {
    public static func tell(_ result: TellResult, a: String, b: String) -> String {
        let sentence: String
        switch result.verdict {
        case .canTell: sentence = "You can tell."
        case .tooClose: sentence = "Too close to call."
        case .guessing: sentence = "You were guessing."
        }
        let gap = result.gap
        let gapLine = gap.maxDifference == 0
            ? "The two never differ."
            : "Largest gap \(Format.fixed(gap.maxDifference * 100, 1))% of the travel at \(Format.fixed(gap.time * 1000, 0)) ms."
        return """
        Tell: blind test, \(result.rounds) rounds
        A  \(a)
        B  \(b)
        \(result.correct) of \(result.rounds) correct, p = \(Stats.formatP(result.pValue)). \(sentence)
        \(gapLine)
        """
    }

    /// The p-value as a frequency a non-statistician can picture. Denominators are fixed so the
    /// number a person reads is always a whole count out of a round total.
    public static func plainChance(_ p: Double) -> String {
        let prefix = "Pure guessing does this well"
        if p < 0.00005 { return "\(prefix) fewer than 1 time in 10,000." }
        let (denominator, label): (Double, String) =
            p >= 0.01 ? (100, "100") : p >= 0.001 ? (1000, "1,000") : (10000, "10,000")
        let count = max(1, Int((p * denominator).rounded()))
        return "\(prefix) \(count) \(count == 1 ? "time" : "times") in \(label)."
    }

    public static func limit(
        _ result: LimitResult, reference: MotionSpec, referenceText: String? = nil, refreshRate: Double
    ) -> String {
        let name = result.dimension.rawValue
        let finding: String
        switch result.dimension {
        case .duration:
            let milliseconds = reference.settlingDuration * 1000
            let ms = Format.fixed(milliseconds, 0)
            if result.hitCeiling {
                finding = "You could not reliably feel even a 100% change in duration."
            } else if result.hitFloor {
                finding = "You felt even the smallest change tested, 0.5% in duration."
            } else {
                finding = "You can feel a \(Format.fixed(result.threshold * 100, 0))% change in duration. "
                    + "At \(ms) ms that is \(Format.fixed(result.threshold * milliseconds, 0)) ms."
            }
        case .bounce:
            if result.hitCeiling {
                finding = "You could not reliably feel the largest change in bounce that was tested."
            } else if result.hitFloor {
                finding = "You felt even the smallest change tested, 0.005 in bounce."
            } else {
                finding = "You can feel a change of \(Format.fixed(result.threshold, 2)) in bounce."
            }
        }
        return """
        Limit: smallest change you can feel, \(name)
        \(referenceText ?? reference.swiftUICode)
        \(finding)
        \(result.trials) trials, \(result.reversals) reversals, \(Format.fixed(refreshRate, 0)) Hz display.
        """
    }
}

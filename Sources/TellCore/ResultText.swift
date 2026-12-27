import Foundation

/// Plain-text summaries for Copy Result. `a`, `b` and `referenceText` are what the person typed.
public enum ResultText {
    public static func tell(
        _ result: TellResult, a: String, b: String, travel: Double = LogEntry.defaultTravel, refreshRate: Double
    ) -> String {
        var sentence: String
        switch result.verdict {
        case .canTell: sentence = "You can tell."
        case .tooClose: sentence = "Too close to call."
        case .guessing: sentence = "You were guessing."
        }
        if let note = verdictNote(result.verdict, rounds: result.rounds) { sentence += " " + note }
        let gap = result.gap
        let gapLine = gap.maxDifference == 0 ? "The two never differ." : "Largest gap \(gapLine(gap, travel: travel))."
        return """
        Tell: blind test, \(result.rounds) rounds
        A  \(a)
        B  \(b)
        \(result.correct) of \(result.rounds) correct, p = \(Stats.formatP(result.pValue)). \(sentence)
        \(gapLine)
        \(Format.fixed(refreshRate, 0)) Hz display.
        """
    }

    /// The sentence that follows the verdict. Nil is kept for a verdict that might need none.
    public static func verdictNote(_ verdict: Verdict, rounds: Int) -> String? {
        switch verdict {
        case .canTell: return "For you, on this display, these two are different motions."
        case .guessing: return "Over \(rounds) rounds, on this display, you could not tell these two apart."
        case .tooClose: return rounds < 24 ? "Run it again with 24 rounds to settle it." : "Even 24 rounds did not settle it."
        }
    }

    /// The Limit finding as a display line without its full stop. The result screen, the Logbook row and the card all say it this way.
    public static func limitHeadline(_ result: LimitResult, reference: MotionSpec) -> String {
        LimitText.summary(result, reference: reference).headline
    }

    /// `77 pt · 9.6% of the travel, at 98 ms`: the largest gap against the travel the test used.
    public static func gapLine(_ gap: Gap, travel: Double) -> String {
        "\(gapPoints(gap, travel: travel)) pt \u{00B7} \(Format.fixed(gap.maxDifference * 100, 1))% of the travel, at \(Format.fixed(gap.time * 1000, 0)) ms"
    }

    /// The gap in whole points, or `<1` when it rounds to nothing.
    public static func gapPoints(_ gap: Gap, travel: Double) -> String {
        let points = gap.maxDifference * travel
        return points < 1 ? "<1" : Format.fixed(points.rounded(), 0)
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
        let summary = LimitText.summary(result, reference: reference)
        let finding = ["\(limitHeadline(result, reference: reference)) in \(name).", summary.detail, summary.stopped].compactMap { $0 }.joined(separator: " ")
        return """
        Limit: smallest change you can feel, \(name)
        \(referenceText ?? reference.swiftUICode)
        \(finding)
        \(result.trials) trials, \(result.reversals) turns, \(Format.fixed(refreshRate, 0)) Hz display.
        """
    }
}

import Foundation

/// Plain-text summaries for Copy Result. `a`, `b` and `referenceText` are what the person typed.
public enum ResultText {
    public static func tell(
        _ result: TellResult, a: String, b: String, travel: Double = LogEntry.defaultTravel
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
        """
    }

    /// What follows the verdict when the verdict alone leaves a question open, or nil when it does not.
    public static func verdictNote(_ verdict: Verdict, rounds: Int) -> String? {
        switch verdict {
        case .canTell: return nil
        case .guessing: return "For you, on this display, these two are the same motion."
        case .tooClose: return rounds < 24 ? "Run it again with 24 rounds to settle it." : "Even 24 rounds did not settle it."
        }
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
        let finding: String
        switch (result.dimension, summary.outcome) {
        case (_, .ceiling): finding = "\(summary.headline) in \(name)."
        case (_, .floor): finding = "\(summary.headline) in \(name). \(summary.detail)"
        case (.duration, .measured):
            let change = LimitText.percentText(result.threshold)
            finding = "You can feel \(LimitText.article(before: change).lowercased()) \(change) change in duration. "
                + "At \(Format.fixed(reference.settlingDuration * 1000, 0)) ms that is "
                + "\(Format.fixed(result.threshold * reference.settlingDuration * 1000, 0)) ms."
        case (.bounce, .measured):
            finding = "You can feel a change of \(Format.fixed(result.threshold, 2)) in bounce."
        }
        return """
        Limit: smallest change you can feel, \(name)
        \(referenceText ?? reference.swiftUICode)
        \(finding)
        \(result.trials) trials, \(result.reversals) reversals, \(Format.fixed(refreshRate, 0)) Hz display.
        """
    }
}

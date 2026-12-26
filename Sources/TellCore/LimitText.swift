import Foundation

/// Everything the Limit result, the Logbook and the saved card say about a finished staircase, worked out once
/// so the three always agree. Every figure comes from the `LimitResult`, never from a literal.
public struct LimitSummary: Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case measured, floor, ceiling }

    public let outcome: Outcome
    /// The display line without its full stop, which the screen sets in vermilion.
    public let headline: String
    public let detail: String
    /// `8.9 %` for the table, or the words for a floor or ceiling.
    public let thresholdCell: String
    /// The same cell split for the table's big figure and its small unit: `8.9` and ` %`, `<0.5` and ` %`, `None` and ``.
    public let thresholdValue: String
    public let thresholdUnit: String
    /// Duration only, and only for a measured threshold.
    public let millisecondsCell: String?
    /// The value at the right end of the threshold line on the staircase.
    public let thresholdLabel: String
}

public enum LimitText {
    public static let floorPercent = 0.5

    public static func summary(_ result: LimitResult, reference: MotionSpec) -> LimitSummary {
        if result.hitCeiling {
            return LimitSummary(
                outcome: .ceiling, headline: "No limit found", detail: "This test could not find your limit.",
                thresholdCell: "Not found", thresholdValue: "None", thresholdUnit: "", millisecondsCell: nil, thresholdLabel: "No limit")
        }
        if result.hitFloor {
            let floor = "\(Format.trimmed(floorPercent, 1))%"
            return LimitSummary(
                outcome: .floor, headline: "Below \(floor)",
                detail: "You reached the floor of this test. You were still telling them apart at \(floor).",
                thresholdCell: "Below \(Format.trimmed(floorPercent, 1)) %",
                thresholdValue: "<\(Format.trimmed(floorPercent, 1))", thresholdUnit: " %", millisecondsCell: nil, thresholdLabel: "Below \(floor)")
        }
        let percent = percentText(result.threshold)
        switch result.dimension {
        case .duration:
            let milliseconds = reference.settlingDuration * 1000
            let change = Format.fixed(result.threshold * milliseconds, 0)
            return LimitSummary(
                outcome: .measured, headline: "You can feel \(percent)",
                detail: "A \(percent) change in duration. At \(Format.fixed(milliseconds, 0)) ms that is \(change) ms.",
                thresholdCell: "\(oneDecimal(result.threshold)) %", thresholdValue: oneDecimal(result.threshold),
                thresholdUnit: " %", millisecondsCell: "\(change) ms", thresholdLabel: oneDecimal(result.threshold) + "%")
        case .bounce:
            return LimitSummary(
                outcome: .measured, headline: "You can feel \(percent)",
                detail: ["A \(percent) change in bounce.", dampingSentence(result, reference: reference)].compactMap { $0 }.joined(separator: " "),
                thresholdCell: "\(oneDecimal(result.threshold)) %", thresholdValue: oneDecimal(result.threshold),
                thresholdUnit: " %", millisecondsCell: nil, thresholdLabel: oneDecimal(result.threshold) + "%")
        }
    }

    /// The staircase plot as one spoken sentence group, for VoiceOver and for the saved card's description.
    public static func staircaseDescription(_ result: LimitResult, summary: LimitSummary) -> String {
        guard let first = result.deltas.first, let last = result.deltas.last else {
            return "Staircase. The steps were not kept for this test. \(summary.headline)."
        }
        var parts = [
            "Staircase of \(result.deltas.count) rounds.",
            "It started at \(percentText(first)) and ended at \(percentText(last)).",
        ]
        if !result.reversalRounds.isEmpty {
            let rounds = result.reversalRounds.map { String($0 + 1) }.joined(separator: ", ")
            parts.append("It turned around at rounds \(rounds).")
        }
        parts.append(summary.outcome == .ceiling ? "No limit found." : "Threshold \(summary.thresholdLabel).")
        return parts.joined(separator: " ")
    }

    /// Whole percent, or one decimal below 1%: `9%`, `0.7%`.
    public static func percentText(_ fraction: Double) -> String {
        let percent = fraction * 100
        return (percent >= 1 ? Format.fixed(percent, 0) : Format.fixed(percent, 1)) + "%"
    }

    private static func oneDecimal(_ fraction: Double) -> String { Format.fixed(fraction * 100, 1) }

    /// The absolute figure for bounce: the damping ratio of the reference against the one that was just noticeable.
    private static func dampingSentence(_ result: LimitResult, reference: MotionSpec) -> String? {
        guard case let .spring(_, ratio) = reference else { return nil }
        return "Damping \(Format.fixed(ratio, 2)) against \(Format.fixed(max(ratio - result.threshold, 0), 2))."
    }
}

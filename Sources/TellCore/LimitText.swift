import Foundation

/// Everything the Limit result, the Logbook and the saved card say about a finished staircase, worked out once
/// so the three always agree. Every figure comes from the `LimitResult`, never from a literal.
public struct LimitSummary: Equatable, Sendable {
    public enum Outcome: Equatable, Sendable { case measured, floor, ceiling }

    public let outcome: Outcome
    /// The display line without its full stop, which the screen sets in vermilion.
    public let headline: String
    public let detail: String
    /// One line on why a floor or ceiling result ended where it did, nil for a measured threshold.
    public let stopped: String?
    /// `8.9%` for the table, or the words for a floor or ceiling.
    public let thresholdCell: String
    /// The same cell split for the table's big figure and its small unit: `8.9` and `%`, `<0.5` and `%`, `None` and ``.
    public let thresholdValue: String
    public let thresholdUnit: String
    /// Duration only, and only for a measured threshold.
    public let millisecondsCell: String?
    /// The third figure of the result table. A duration test says what the change came to in time and a bounce test on
    /// a spring the damping it came to, the same figure the sentence above gives; anything else says the percentage.
    public internal(set) var changeLabel = "Threshold"
    public internal(set) var changeValue = ""
    public internal(set) var changeUnit = ""
    /// The value at the right end of the threshold line on the staircase.
    public let thresholdLabel: String
    /// The smallest change the run presented, for the fourth figure: `6.0%`, split as `6.0` and `%`. An en dash when the steps were not kept.
    public internal(set) var smallestTriedCell = "\u{2013}"
    public internal(set) var smallestTriedValue = "\u{2013}"
    public internal(set) var smallestTriedUnit = ""
}

public enum LimitText {
    public static let floorPercent = 0.5
    /// A ceiling run that guessing would do this badly at most this often is reported as wrong, not as unnoticed.
    public static let backwardsChance = 0.05
    static let millisecondsLabel = "In milliseconds"

    /// What the Bench and the running test both say under the ticks: what a turn is and when the test ends.
    public static var turnNote: String { turnNoteLines.joined(separator: " ") }

    /// The same note as its two sentences, for a place too narrow to hold it on one line.
    public static var turnNoteLines: [String] {
        [
            "A turn is where the staircase changes direction.",
            "The test ends after \(LimitSession.maxReversals) turns, or \(LimitSession.maxTrials) rounds.",
        ]
    }

    public static func summary(_ result: LimitResult, reference: MotionSpec) -> LimitSummary {
        var summary = outcome(result, reference: reference)
        (summary.changeLabel, summary.changeValue, summary.changeUnit) = changeFigure(result, reference: reference, summary: summary)
        if let smallest = result.deltas.filter({ $0 > 0 }).min() {
            let text = percentText(smallest)
            summary.smallestTriedCell = text
            summary.smallestTriedValue = String(text.dropLast())
            summary.smallestTriedUnit = "%"
        }
        return summary
    }

    private static func changeFigure(
        _ result: LimitResult, reference: MotionSpec, summary: LimitSummary
    ) -> (label: String, value: String, unit: String) {
        let percent = ("Threshold", summary.thresholdValue, summary.thresholdUnit)
        switch (result.dimension, reference) {
        case (.duration, _):
            let milliseconds = reference.settlingDuration * 1000
            switch summary.outcome {
            case .ceiling: return (Self.millisecondsLabel, ">" + Format.fixed(milliseconds, 0), " ms")
            case .floor:
                let least = Format.fixed(milliseconds * floorPercent / 100, 0)
                return (Self.millisecondsLabel, "<" + (least == "0" ? "1" : least), " ms")
            case .measured: return (Self.millisecondsLabel, Format.fixed(result.threshold * milliseconds, 0), " ms")
            }
        case let (.bounce, .spring(_, ratio)):
            switch summary.outcome {
            case .ceiling: return ("Damping", "None", "")
            case .floor: return percent
            case .measured: return ("Damping", Format.fixed(max(ratio - result.threshold, 0), 2), "")
            }
        case (.bounce, _): return percent
        }
    }

    private static func outcome(_ result: LimitResult, reference: MotionSpec) -> LimitSummary {
        if result.hitCeiling {
            let largest = percentText(result.threshold)
            let advice = "Try a different spec as A, or run the blind test on two specs you believe differ."
            var headline = "Not felt at \(largest)"
            var detail: String
            switch result.dimension {
            case .duration: detail = "Even double the duration went unnoticed. Try a longer animation."
            case .bounce: detail = "Even the least damped version of A went unnoticed. \(advice)"
            }
            if let right = result.rightAnswers, Stats.binomialLowerTail(correct: right, of: result.trials) <= backwardsChance {
                let asked = result.dimension == .duration ? "quicker" : "bouncier"
                headline = "Wrong \(result.trials - right) of \(result.trials)"
                detail = "Guessing is rarely this wrong. You may have picked the other play each time. Run it again and choose the \(asked) play."
            }
            return LimitSummary(
                outcome: .ceiling, headline: headline, detail: detail,
                stopped: stopNote(result, run: LimitSession.ceilingRun, wrong: true),
                thresholdCell: "Not found", thresholdValue: ">" + String(percentText(result.threshold).dropLast()), thresholdUnit: "%",
                millisecondsCell: nil, thresholdLabel: "Not felt")
        }
        if result.hitFloor {
            let floor = "\(Format.trimmed(floorPercent, 1))%"
            let change: String
            switch result.dimension {
            case .duration:
                let milliseconds = reference.settlingDuration * 1000
                change = "At \(Format.fixed(milliseconds, 0)) ms, \(floor) is \(Format.fixed(milliseconds * floorPercent / 100, 0)) ms."
            case .bounce:
                let damping: String
                if case let .spring(_, ratio) = reference { damping = "At damping \(Format.fixed(ratio, 2)), " } else { damping = "" }
                change = damping + "\(floor) is \(Format.fixed(floorPercent / 100, 3))."
            }
            return LimitSummary(
                outcome: .floor, headline: "Below \(floor)", detail: "You were right at every size this test can make. \(change)",
                stopped: stopNote(result, run: LimitSession.floorRun, wrong: false),
                thresholdCell: "Below \(Format.trimmed(floorPercent, 1))%",
                thresholdValue: "<\(Format.trimmed(floorPercent, 1))", thresholdUnit: "%", millisecondsCell: nil, thresholdLabel: "Below \(floor)")
        }
        let percent = percentText(result.threshold)
        let value = String(percent.dropLast())
        switch result.dimension {
        case .duration:
            let milliseconds = reference.settlingDuration * 1000
            let change = Format.fixed(result.threshold * milliseconds, 0)
            return LimitSummary(
                outcome: .measured, headline: "You can feel \(percent)",
                detail: "A settles in \(Format.fixed(milliseconds, 0)) ms. You notice a \(change) ms change (\(percent)).",
                stopped: nil, thresholdCell: "\(value)%", thresholdValue: value,
                thresholdUnit: "%", millisecondsCell: "\(change) ms", thresholdLabel: percent)
        case .bounce:
            let detail: String
            if case let .spring(_, ratio) = reference {
                detail = "A has damping \(Format.fixed(ratio, 2)). You notice a change to \(Format.fixed(max(ratio - result.threshold, 0), 2)) (\(percent))."
            } else {
                detail = "You notice a \(percent) change in bounce."
            }
            return LimitSummary(
                outcome: .measured, headline: "You can feel \(percent)", detail: detail, stopped: nil,
                thresholdCell: "\(value)%", thresholdValue: value,
                thresholdUnit: "%", millisecondsCell: nil, thresholdLabel: percent)
        }
    }

    /// Why the staircase ended before it found a turn: the run that stops it, or, when it ran out of rounds on the
    /// bound, where its last rounds sat.
    private static func stopNote(_ result: LimitResult, run: Int, wrong: Bool) -> String {
        let end = wrong ? "largest" : "smallest"
        if result.trials < LimitSession.maxTrials {
            return "Ended at the \(wrong ? "ceiling" : "floor"). You were \(wrong ? "wrong" : "right") \(number(run)) times in a row at the \(end) change Tell can make."
        }
        return "The last rounds were at the \(end) change Tell can make."
    }

    private static func number(_ count: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return words.indices.contains(count) ? words[count] : String(count)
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
            parts.append("It turned at rounds \(rounds).")
        }
        parts.append(summary.outcome == .ceiling ? "\(summary.headline)." : "Threshold \(summary.thresholdLabel).")
        return parts.joined(separator: " ")
    }

    /// One decimal below 10%, whole from 10%: `0.7%`, `8.9%`, `11%`.
    public static func percentText(_ fraction: Double) -> String { Format.percent(fraction * 100) }
}

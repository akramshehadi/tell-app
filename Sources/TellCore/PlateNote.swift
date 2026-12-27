import Foundation

/// Where the plate's gap note may stand: beside the bracket, never within `clearance` of the Start or End rule.
public enum PlateNote {
    public enum Side: Sendable { case right, left }

    /// Points kept between the note and the bracket's end.
    public static let bracketGap = 16.0
    /// Points kept between the note and either vertical rule.
    public static let clearance = 6.0

    /// The note's left edge on `side` of the bracket spanning `bracketLeft...bracketRight`, or nil when no spot
    /// within `bounds` keeps the whole box off both rules. A note that would touch a rule slides further from the
    /// bracket until it is clear of it.
    public static func place(
        side: Side, width: Double, bracketLeft: Double, bracketRight: Double, rules: [Double], bounds: ClosedRange<Double>
    ) -> Double? {
        var x = side == .right ? bracketRight + bracketGap : bracketLeft - bracketGap - width
        for _ in 0...rules.count {
            guard let rule = rules.first(where: { x < $0 + clearance && x + width > $0 - clearance }) else { break }
            x = side == .right ? rule + clearance : rule - clearance - width
        }
        let clear = rules.allSatisfy { x >= $0 + clearance || x + width <= $0 - clearance }
        return clear && x >= bounds.lowerBound && x + width <= bounds.upperBound ? x : nil
    }
}

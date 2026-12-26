import Foundation

public enum Harder {
    /// Text for a new B halfway between A and B, written in B's dialect. Nil when the two are different
    /// kinds, or when the middle is A to 4 decimal places (nothing left to move).
    /// A bare `300ms` counts as CSS, because that is what it is.
    public static func halfway(a: ParsedSpec, b: ParsedSpec) -> String? {
        let middle: MotionSpec
        let start: MotionSpec
        switch (a.spec, b.spec) {
        case let (.spring(r1, z1), .spring(r2, z2)):
            middle = .spring(response: mean(r1, r2), dampingRatio: mean(z1, z2))
            start = .spring(response: round4(r1), dampingRatio: round4(z1))
        case let (.bezier(a1, a2, a3, a4, ad), .bezier(b1, b2, b3, b4, bd)):
            middle = .bezier(x1: mean(a1, b1), y1: mean(a2, b2), x2: mean(a3, b3), y2: mean(a4, b4), duration: mean(ad, bd))
            start = .bezier(x1: round4(a1), y1: round4(a2), x2: round4(a3), y2: round4(a4), duration: round4(ad))
        case let (.linear(ad), .linear(bd)):
            middle = .linear(duration: mean(ad, bd))
            start = .linear(duration: round4(ad))
        default:
            return nil
        }
        guard middle != start else { return nil }
        let css = b.dialect == .css || b.dialect == .shorthand
        return (css ? middle.cssCode : nil) ?? middle.swiftUICode
    }

    /// Rounded to what the generated text can carry, so the text parses back to exactly this value.
    private static func mean(_ x: Double, _ y: Double) -> Double { round4((x + y) / 2) }

    private static func round4(_ x: Double) -> Double { (x * 10_000).rounded() / 10_000 }
}

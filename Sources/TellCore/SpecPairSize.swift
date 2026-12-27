import Foundation

/// The two Bench spec fields are read side by side, so what each would be set at on its own gives way to one size.
public enum SpecPairSize {
    /// The smallest of the sizes the lines were fitted to, and never under `floor`. Without any line it is `floor`.
    public static func shared(_ fitted: [Double], floor: Double) -> Double {
        max(floor, fitted.min() ?? floor)
    }
}

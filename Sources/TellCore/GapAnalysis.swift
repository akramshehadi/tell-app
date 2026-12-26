import Foundation

public struct Gap: Equatable, Codable, Sendable {
    public let maxDifference: Double
    public let time: Double
    public let window: Double

    public init(maxDifference: Double, time: Double, window: Double) {
        self.maxDifference = maxDifference
        self.time = time
        self.window = window
    }
}

public enum GapAnalysis {
    private static let step = 0.001

    /// Largest difference in progress between the two, sampled at 1 ms over the longer settling time.
    public static func gap(_ a: MotionSpec, _ b: MotionSpec) -> Gap {
        let window = max(a.settlingDuration, b.settlingDuration)
        let steps = Int((window / step).rounded())
        var best = 0.0
        var bestTime = 0.0
        for k in 0...steps {
            let t = Double(k) * step
            let difference = abs(a.progress(at: t) - b.progress(at: t))
            if difference > best {
                best = difference
                bestTime = t
            }
        }
        return Gap(maxDifference: best, time: bestTime, window: window)
    }

    /// Progress at `count` equal time steps from 0 to `window` inclusive.
    public static func exposures(_ s: MotionSpec, count: Int, window: Double) -> [Double] {
        guard count > 0 else { return [] }
        guard count > 1 else { return [s.progress(at: 0)] }
        return (0..<count).map { s.progress(at: window * Double($0) / Double(count - 1)) }
    }

    public static func isBelowDisplayResolution(_ gap: Gap, travelPoints: Double, scale: Double) -> Bool {
        gap.maxDifference * travelPoints * scale < 1
    }
}

import Foundation
import SwiftUI

public enum MotionSpec: Equatable, Hashable, Codable, Sendable {
    case spring(response: Double, dampingRatio: Double)          // seconds, zeta > 0
    case bezier(x1: Double, y1: Double, x2: Double, y2: Double, duration: Double)
    case linear(duration: Double)

    /// Settling is scanned at this step and never past `settleScanLimit`.
    private static let sampleStep = 0.001
    private static let settleScanLimit = 30.0
    private static let settleTolerance = 0.001

    public func progress(at t: Double) -> Double {
        if t <= 0 { return 0 }
        switch self {
        case let .spring(response, dampingRatio):
            return Spring(response: response, dampingRatio: dampingRatio)
                .value(target: 1.0, initialVelocity: 0.0, time: t)
        case let .bezier(x1, y1, x2, y2, duration):
            if t >= duration { return 1 }
            return Self.bezierY(x1, y1, x2, y2, atX: t / duration)
        case let .linear(duration):
            return t >= duration ? 1 : t / duration
        }
    }

    /// Springs: the first time after which |1 - progress| stays under 0.001, found by scanning at 1 ms.
    /// This differs from `Spring.settlingDuration`, which uses Apple's own epsilon.
    public var settlingDuration: Double {
        switch self {
        case let .bezier(_, _, _, _, duration), let .linear(duration):
            return duration
        case let .spring(response, dampingRatio):
            let spring = Spring(response: response, dampingRatio: dampingRatio)
            let steps = Int(Self.settleScanLimit / Self.sampleStep)
            var lastOutside = -1
            for k in 0...steps {
                let value = spring.value(target: 1.0, initialVelocity: 0.0, time: Double(k) * Self.sampleStep)
                if abs(1 - value) >= Self.settleTolerance { lastOutside = k }
            }
            return Double(lastOutside + 1) * Self.sampleStep
        }
    }

    public var peakOvershoot: Double {
        if case .linear = self { return 0 }
        let steps = Int((settlingDuration / Self.sampleStep).rounded(.up))
        var peak = 0.0
        for k in 0...max(steps, 1) {
            peak = max(peak, progress(at: Double(k) * Self.sampleStep) - 1)
        }
        return peak
    }

    /// How far below the start the motion dips, as a fraction of the travel; 0 when it never does.
    public var peakUndershoot: Double {
        if case .linear = self { return 0 }
        let steps = Int((settlingDuration / Self.sampleStep).rounded(.up))
        var low = 0.0
        for k in 0...max(steps, 1) {
            low = min(low, progress(at: Double(k) * Self.sampleStep))
        }
        return -low
    }

    public func scaled(time factor: Double) -> MotionSpec {
        switch self {
        case let .spring(response, dampingRatio):
            return .spring(response: response * factor, dampingRatio: dampingRatio)
        case let .bezier(x1, y1, x2, y2, duration):
            return .bezier(x1: x1, y1: y1, x2: x2, y2: y2, duration: duration * factor)
        case let .linear(duration):
            return .linear(duration: duration * factor)
        }
    }

    /// Nil for curves, and for a bounce that would leave no positive damping ratio.
    public func withBounce(_ bounce: Double) -> MotionSpec? {
        guard case let .spring(response, _) = self else { return nil }
        let ratio = 1 - bounce
        guard ratio.isFinite, ratio > 0 else { return nil }
        return .spring(response: response, dampingRatio: ratio)
    }

    public var swiftUICode: String {
        switch self {
        case let .spring(response, dampingRatio):
            return ".spring(response: \(Format.trimmed(response)), dampingFraction: \(Format.trimmed(dampingRatio)))"
        case let .bezier(x1, y1, x2, y2, duration):
            let points = [x1, y1, x2, y2].map { Format.trimmed($0) }.joined(separator: ", ")
            return ".timingCurve(\(points), duration: \(Format.trimmed(duration)))"
        case let .linear(duration):
            return ".linear(duration: \(Format.trimmed(duration)))"
        }
    }

    public var cssCode: String? {
        switch self {
        case .spring:
            return nil
        case let .bezier(x1, y1, x2, y2, duration):
            let points = [x1, y1, x2, y2].map { Format.trimmed($0) }.joined(separator: ", ")
            return "cubic-bezier(\(points)) \(Format.trimmed(duration * 1000, 1))ms"
        case let .linear(duration):
            return "linear \(Format.trimmed(duration * 1000, 1))ms"
        }
    }

    public var summary: String {
        let overshoot = peakOvershoot
        let dip = peakUndershoot
        var tail = overshoot >= 0.0005 ? ", overshoots \(Format.fixed(overshoot * 100, 1))%" : ""
        if dip >= 0.0005 { tail += ", dips \(Format.fixed(dip * 100, 1))% below the start" }
        switch self {
        case .spring:
            return "spring, settles in \(Format.fixed(settlingDuration, 2)) s\(tail)"
        case .bezier, .linear:
            return "curve, \(Format.fixed(settlingDuration * 1000, 0)) ms\(tail)"
        }
    }

    private static func bezierY(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, atX x: Double) -> Double {
        func coordinate(_ s: Double, _ p1: Double, _ p2: Double) -> Double {
            let u = 1 - s
            return 3 * u * u * s * p1 + 3 * u * s * s * p2 + s * s * s
        }
        func slope(_ s: Double, _ p1: Double, _ p2: Double) -> Double {
            let u = 1 - s
            return 3 * u * u * p1 + 6 * u * s * (p2 - p1) + 3 * s * s * (1 - p2)
        }
        var s = x
        var solved = false
        for _ in 0..<12 {
            let error = coordinate(s, x1, x2) - x
            if abs(error) < 1e-12 { solved = true; break }
            let derivative = slope(s, x1, x2)
            if abs(derivative) < 1e-9 { break }
            s -= error / derivative
            if s < 0 || s > 1 { break }
        }
        if !solved {
            var low = 0.0, high = 1.0
            for _ in 0..<60 {
                s = (low + high) / 2
                if coordinate(s, x1, x2) < x { low = s } else { high = s }
            }
        }
        return coordinate(s, y1, y2)
    }
}

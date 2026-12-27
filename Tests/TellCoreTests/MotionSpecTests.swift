import SwiftUI
import XCTest
@testable import TellCore

final class MotionSpecTests: XCTestCase {
    private let spring = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)

    private func closedForm(response: Double, zeta: Double, t: Double) -> Double {
        let w0 = 2 * Double.pi / response
        if zeta < 1 {
            let wd = w0 * (1 - zeta * zeta).squareRoot()
            return 1 - exp(-zeta * w0 * t) * (cos(wd * t) + zeta * w0 / wd * sin(wd * t))
        }
        if zeta == 1 { return 1 - exp(-w0 * t) * (1 + w0 * t) }
        let root = (zeta * zeta - 1).squareRoot()
        let s1 = -w0 * (zeta - root), s2 = -w0 * (zeta + root)
        return 1 - (s2 * exp(s1 * t) - s1 * exp(s2 * t)) / (s2 - s1)
    }

    func testSpringProgressMatchesClosedForm() {
        for zeta in [0.3, 0.8, 1.0, 1.7] {
            let spec = MotionSpec.spring(response: 0.4, dampingRatio: zeta)
            for k in 1...100 {
                let t = Double(k) * 0.01
                XCTAssertEqual(spec.progress(at: t), closedForm(response: 0.4, zeta: zeta, t: t), accuracy: 1e-6, "zeta \(zeta) t \(t)")
            }
        }
    }

    func testProgressIsMatchedToSwiftUISpring() {
        let apple = Spring(response: 0.35, dampingRatio: 0.8)
        for t in stride(from: 0.0, through: 1.0, by: 0.05) {
            XCTAssertEqual(spring.progress(at: t), t <= 0 ? 0 : apple.value(target: 1.0, initialVelocity: 0.0, time: t), accuracy: 1e-12)
        }
    }

    func testProgressIsZeroAtOrBeforeStart() {
        for spec in [spring, .bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3), .linear(duration: 0.3)] {
            XCTAssertEqual(spec.progress(at: 0), 0)
            XCTAssertEqual(spec.progress(at: -1), 0)
        }
    }

    func testBezierEndPoints() {
        let curve = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3)
        XCTAssertEqual(curve.progress(at: 0.3), 1)
        XCTAssertEqual(curve.progress(at: 5), 1)
        XCTAssertEqual(curve.progress(at: 0.3 - 1e-9), 1, accuracy: 1e-6)
        XCTAssertEqual(curve.progress(at: 1e-9), 0, accuracy: 1e-6)
    }

    func testBezierSolvesXMonotonically() {
        // With control points on the diagonal, y(u) = x(u), so progress must equal t / duration exactly.
        let diagonal = MotionSpec.bezier(x1: 1.0 / 3, y1: 1.0 / 3, x2: 2.0 / 3, y2: 2.0 / 3, duration: 2)
        var previous = 0.0
        for k in 1...200 {
            let t = Double(k) * 0.01
            XCTAssertEqual(diagonal.progress(at: t), t / 2, accuracy: 1e-9)
            let value = MotionSpec.bezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, duration: 2).progress(at: t)
            XCTAssertGreaterThanOrEqual(value, previous)
            previous = value
        }
    }

    func testBezierSteepCurveFallsBackToBisection() {
        // x1 = 0 and x2 = 1 makes dx/dt zero at both ends, which defeats Newton's method there.
        let steep = MotionSpec.bezier(x1: 0, y1: 1, x2: 1, y2: 0, duration: 1)
        XCTAssertEqual(steep.progress(at: 0.5), 0.5, accuracy: 1e-9)
        for x in [0.001, 0.01, 0.3, 0.99, 0.999] {
            // x(t) = 3t^2 - 2t^3 and y(t) = 3t(1-t)^2 + t^3, solved independently by bisection.
            var low = 0.0, high = 1.0
            for _ in 0..<80 {
                let mid = (low + high) / 2
                if 3 * mid * mid - 2 * mid * mid * mid < x { low = mid } else { high = mid }
            }
            let expected = 3 * low * (1 - low) * (1 - low) + low * low * low
            XCTAssertEqual(steep.progress(at: x), expected, accuracy: 1e-7, "x = \(x)")
        }
    }

    func testCSSEaseAtHalfway() {
        let ease = MotionSpec.bezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, duration: 1)
        XCTAssertEqual(ease.progress(at: 0.5), 0.8024, accuracy: 0.0001)
    }

    func testLinearProgress() {
        let linear = MotionSpec.linear(duration: 0.4)
        XCTAssertEqual(linear.progress(at: 0.1), 0.25, accuracy: 1e-12)
        XCTAssertEqual(linear.progress(at: 0.4), 1)
        XCTAssertEqual(linear.progress(at: 9), 1)
    }

    func testSettlingDurationOfCurvesIsTheirDuration() {
        XCTAssertEqual(MotionSpec.linear(duration: 0.4).settlingDuration, 0.4)
        XCTAssertEqual(MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3).settlingDuration, 0.3)
    }

    func testSpringSettlingDurationIsTheLastTimeOutsideTolerance() {
        let settle = spring.settlingDuration
        XCTAssertGreaterThan(settle, 0.3)
        XCTAssertLessThan(settle, 1.5)
        XCTAssertGreaterThanOrEqual(abs(1 - spring.progress(at: settle - 0.001)), 0.001)
        var t = settle
        while t < settle + 3 {
            XCTAssertLessThan(abs(1 - spring.progress(at: t)), 0.001, "t \(t)")
            t += 0.001
        }
    }

    func testSpringSettlingDurationDiffersFromApplesSettlingDuration() {
        // Apple's Spring.settlingDuration uses its own epsilon, so it is not the number the gap window uses.
        let apple = Spring(response: 0.35, dampingRatio: 0.8).settlingDuration
        XCTAssertNotEqual(spring.settlingDuration, apple, accuracy: 0.005)
    }

    func testPeakOvershootMatchesClosedForm() {
        let expected = exp(-Double.pi * 0.8 / (1 - 0.64).squareRoot())
        XCTAssertEqual(spring.peakOvershoot, expected, accuracy: 1e-4)
        XCTAssertEqual(MotionSpec.spring(response: 0.5, dampingRatio: 1).peakOvershoot, 0, accuracy: 1e-9)
        XCTAssertEqual(MotionSpec.spring(response: 0.5, dampingRatio: 2).peakOvershoot, 0, accuracy: 1e-9)
    }

    func testPeakOvershootOfCurves() {
        XCTAssertEqual(MotionSpec.linear(duration: 0.3).peakOvershoot, 0)
        XCTAssertEqual(MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3).peakOvershoot, 0, accuracy: 1e-12)
        XCTAssertGreaterThan(MotionSpec.bezier(x1: 0.34, y1: 1.56, x2: 0.64, y2: 1, duration: 0.3).peakOvershoot, 0.05)
    }

    func testScaledTime() {
        XCTAssertEqual(spring.scaled(time: 1.4), .spring(response: 0.35 * 1.4, dampingRatio: 0.8))
        XCTAssertEqual(MotionSpec.linear(duration: 0.2).scaled(time: 2), .linear(duration: 0.4))
        XCTAssertEqual(
            MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3).scaled(time: 2),
            .bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.6))
        // The same shape, slower: progress at 2t of the scaled spec equals progress at t of the original.
        XCTAssertEqual(spring.scaled(time: 2).progress(at: 0.4), spring.progress(at: 0.2), accuracy: 1e-9)
    }

    func testWithBounce() throws {
        XCTAssertEqual(spring.withBounce(0.3), .spring(response: 0.35, dampingRatio: 0.7))
        XCTAssertEqual(spring.withBounce(0), .spring(response: 0.35, dampingRatio: 1))
        XCTAssertNil(MotionSpec.linear(duration: 0.3).withBounce(0.2))
        XCTAssertNil(MotionSpec.bezier(x1: 0, y1: 0, x2: 1, y2: 1, duration: 0.3).withBounce(0.2))
        XCTAssertNil(spring.withBounce(1), "A damping ratio of 0 is not a spring")
        XCTAssertNil(spring.withBounce(.nan))
    }

    func testCode() {
        XCTAssertEqual(spring.swiftUICode, ".spring(response: 0.35, dampingFraction: 0.8)")
        XCTAssertNil(spring.cssCode)
        let curve = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3)
        XCTAssertEqual(curve.swiftUICode, ".timingCurve(0.4, 0, 0.2, 1, duration: 0.3)")
        XCTAssertEqual(curve.cssCode, "cubic-bezier(0.4, 0, 0.2, 1) 300ms")
        XCTAssertEqual(MotionSpec.linear(duration: 0.25).swiftUICode, ".linear(duration: 0.25)")
        XCTAssertEqual(MotionSpec.linear(duration: 0.25).cssCode, "linear 250ms")
    }

    func testCodeRoundTripsThroughTheParser() throws {
        for spec in [spring, .bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3), .linear(duration: 0.25)] {
            XCTAssertEqual(try SpecParser.parse(spec.swiftUICode).get().spec, spec)
        }
        let curve = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3)
        XCTAssertEqual(try SpecParser.parse(curve.cssCode ?? "").get().spec, curve)
    }

    func testSummary() {
        XCTAssertEqual(MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3).summary, "curve, 300 ms")
        XCTAssertEqual(MotionSpec.linear(duration: 0.3).summary, "curve, 300 ms")
        let settle = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), spring.settlingDuration)
        XCTAssertEqual(spring.summary, "spring, settles in \(settle) s, overshoots 1.5%")
        XCTAssertFalse(MotionSpec.spring(response: 0.5, dampingRatio: 1).summary.contains("overshoots"))
    }

    func testAPositiveCurveNeverDipsBelowTheStart() {
        XCTAssertEqual(MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3).peakUndershoot, 0, accuracy: 1e-12)
        XCTAssertEqual(MotionSpec.linear(duration: 0.3).peakUndershoot, 0)
        XCTAssertEqual(MotionSpec.spring(response: 0.5, dampingRatio: 1).peakUndershoot, 0, accuracy: 1e-9)
    }

    func testSummaryNamesADipBelowTheStartAsWellAsAnOvershoot() {
        let dip = MotionSpec.bezier(x1: 0.3, y1: -0.8, x2: 0.6, y2: 1, duration: 0.4)
        XCTAssertGreaterThan(dip.peakUndershoot, 0.02)
        XCTAssertEqual(dip.peakOvershoot, 0, accuracy: 1e-12)
        XCTAssertEqual(dip.summary, "curve, 400 ms, dips \(Format.fixed(dip.peakUndershoot * 100, 1))% below the start")
        let both = MotionSpec.bezier(x1: 0.6, y1: -0.5, x2: 0.4, y2: 1.4, duration: 0.5)
        XCTAssertGreaterThan(both.peakOvershoot, 0.02)
        XCTAssertGreaterThan(both.peakUndershoot, 0.02)
        XCTAssertEqual(
            both.summary,
            "curve, 500 ms, overshoots \(Format.fixed(both.peakOvershoot * 100, 1))%, dips \(Format.fixed(both.peakUndershoot * 100, 1))% below the start")
    }

    func testCodableRoundTrip() throws {
        for spec in [spring, .bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3), .linear(duration: 0.25)] {
            let data = try JSONEncoder().encode(spec)
            XCTAssertEqual(try JSONDecoder().decode(MotionSpec.self, from: data), spec)
        }
    }
}

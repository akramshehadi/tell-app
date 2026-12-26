import Foundation

enum Curve: Equatable {
    case spring(response: Double, dampingFraction: Double)
    case cubicBezier(x1: Double, y1: Double, x2: Double, y2: Double, duration: Double)
    case linear(duration: Double)

    func progress(at t: Double) -> Double {
        if t <= 0 { return 0 }
        switch self {
        case let .spring(response, zeta):
            return Curve.springProgress(t, response: response, zeta: zeta)
        case let .cubicBezier(x1, y1, x2, y2, duration):
            if t >= duration { return 1 }
            return Curve.bezierY(x1, y1, x2, y2, atX: t / duration)
        case let .linear(duration):
            return min(t / duration, 1)
        }
    }

    // First time after which |1 - progress| stays below 0.001. Springs are scanned at 1 ms, capped at 10 s.
    var settleTime: Double {
        switch self {
        case let .cubicBezier(_, _, _, _, duration): return duration
        case let .linear(duration): return duration
        case .spring:
            let dt = 0.001
            var last = 0
            for k in 0...10_000 where abs(1 - progress(at: Double(k) * dt)) >= 0.001 { last = k }
            return Double(last + 1) * dt
        }
    }

    var description: String {
        switch self {
        case let .spring(r, z): return "spring(response: \(r), dampingFraction: \(z))"
        case let .cubicBezier(a, b, c, d, dur): return "cubic-bezier(\(a), \(b), \(c), \(d)) \(dur)s"
        case let .linear(dur): return "linear \(dur)s"
        }
    }

    private static func springProgress(_ t: Double, response: Double, zeta: Double) -> Double {
        let w0 = 2 * Double.pi / response
        if abs(zeta - 1) < 1e-9 {
            return 1 - exp(-w0 * t) * (1 + w0 * t)
        }
        if zeta < 1 {
            let wd = w0 * (1 - zeta * zeta).squareRoot()
            return 1 - exp(-zeta * w0 * t) * (cos(wd * t) + (zeta * w0 / wd) * sin(wd * t))
        }
        let root = (zeta * zeta - 1).squareRoot()
        let s1 = -w0 * (zeta - root)
        let s2 = -w0 * (zeta + root)
        return 1 - (s2 * exp(s1 * t) - s1 * exp(s2 * t)) / (s2 - s1)
    }

    private static func bezierY(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, atX x: Double) -> Double {
        func coord(_ s: Double, _ p1: Double, _ p2: Double) -> Double {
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
            let err = coord(s, x1, x2) - x
            if abs(err) < 1e-12 { solved = true; break }
            let d = slope(s, x1, x2)
            if abs(d) < 1e-9 { break }
            s -= err / d
            if s < 0 || s > 1 { break }
        }
        if !solved {
            var lo = 0.0, hi = 1.0
            s = x
            for _ in 0..<80 {
                s = (lo + hi) / 2
                if coord(s, x1, x2) < x { lo = s } else { hi = s }
            }
        }
        return coord(s, y1, y2)
    }
}

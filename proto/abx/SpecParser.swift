import Foundation

enum SpecParser {
    private static let num = #"-?(?:\d+\.?\d*|\.\d+)"#
    private static let dur = "(\(num))\\s*(ms|s)"

    private static let named: [String: (Double, Double, Double, Double)] = [
        "linear": (0, 0, 1, 1),
        "ease": (0.25, 0.1, 0.25, 1),
        "ease-in": (0.42, 0, 1, 1),
        "ease-out": (0, 0, 0.58, 1),
        "ease-in-out": (0.42, 0, 0.58, 1),
        "easein": (0.42, 0, 1, 1),
        "easeout": (0, 0, 0.58, 1),
        "easeinout": (0.42, 0, 0.58, 1),
    ]

    static func parse(_ raw: String) -> Curve? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if s.hasPrefix(".") { s.removeFirst() }

        if let m = match(#"^spring\(\s*(?:response\s*:\s*)?(\#(num))\s*,\s*(?:dampingfraction\s*:\s*)?(\#(num))\s*(?:,[^)]*)?\)$"#, s),
           let r = Double(m[0]), let z = Double(m[1]), r > 0, z >= 0 {
            return .spring(response: r, dampingFraction: z)
        }

        if let m = match(#"^cubic-bezier\(\s*(\#(num))\s*,\s*(\#(num))\s*,\s*(\#(num))\s*,\s*(\#(num))\s*\)\s*(?:\#(dur))?$"#, s),
           let x1 = Double(m[0]), let y1 = Double(m[1]), let x2 = Double(m[2]), let y2 = Double(m[3]),
           (0...1).contains(x1), (0...1).contains(x2) {
            guard let d = duration(m[4], m[5]) else { return nil }
            return .cubicBezier(x1: x1, y1: y1, x2: x2, y2: y2, duration: d)
        }

        if let m = match(#"^(linear|ease-in-out|ease-in|ease-out|ease)\s*(?:\#(dur))?$"#, s), let p = named[m[0]] {
            guard let d = duration(m[1], m[2]) else { return nil }
            return make(p, d)
        }

        if let m = match(#"^(linear|easeinout|easein|easeout|ease)\(\s*(?:duration\s*:\s*)?(\#(num))\s*(?:s)?\s*\)$"#, s),
           let p = named[m[0]], let d = Double(m[1]), d > 0 {
            return make(p, d)
        }
        return nil
    }

    private static func make(_ p: (Double, Double, Double, Double), _ d: Double) -> Curve {
        if p == (0, 0, 1, 1) { return .linear(duration: d) }
        return .cubicBezier(x1: p.0, y1: p.1, x2: p.2, y2: p.3, duration: d)
    }

    // Missing duration defaults to 300 ms.
    private static func duration(_ value: String, _ unit: String) -> Double? {
        if value.isEmpty { return 0.3 }
        guard let v = Double(value), v > 0 else { return nil }
        return unit == "ms" ? v / 1000 : v
    }

    private static func match(_ pattern: String, _ s: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            guard r.location != NSNotFound, let rr = Range(r, in: s) else { return "" }
            return String(s[rr])
        }
    }
}

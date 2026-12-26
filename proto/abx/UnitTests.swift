import Foundation

func runUnitTests() -> Never {
    var failures = 0
    func check(_ name: String, _ ok: Bool, _ detail: String = "") {
        print("\(ok ? "PASS" : "FAIL") \(name)\(detail.isEmpty ? "" : "  [\(detail)]")")
        if !ok { failures += 1 }
    }
    func near(_ a: Double, _ b: Double, _ tol: Double) -> Bool { abs(a - b) <= tol }

    func vec(_ c: Curve?) -> [Double]? {
        switch c {
        case nil: return nil
        case let .spring(r, z)?: return [0, r, z]
        case let .cubicBezier(a, b, cc, d, dur)?: return [1, a, b, cc, d, dur]
        case let .linear(d)?: return [2, d]
        }
    }
    func parses(_ spec: String, as expected: Curve) {
        let got = SpecParser.parse(spec)
        let a = vec(got), b = vec(expected)
        let ok = a != nil && a!.count == b!.count && zip(a!, b!).allSatisfy { near($0, $1, 1e-9) }
        check("parse \(spec)", ok, got.map { $0.description } ?? "nil")
    }

    let ease = (0.25, 0.1, 0.25, 1.0), easeInOut = (0.42, 0.0, 0.58, 1.0)
    parses(".spring(response: 0.35, dampingFraction: 0.8)", as: .spring(response: 0.35, dampingFraction: 0.8))
    parses("spring(0.35, 0.8)", as: .spring(response: 0.35, dampingFraction: 0.8))
    parses("cubic-bezier(0.25, 0.1, 0.25, 1) 300ms", as: .cubicBezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, duration: 0.3))
    parses("cubic-bezier(.4,0,.2,1) 0.3s", as: .cubicBezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3))
    parses("linear 250ms", as: .linear(duration: 0.25))
    parses("ease 300ms", as: .cubicBezier(x1: ease.0, y1: ease.1, x2: ease.2, y2: ease.3, duration: 0.3))
    parses("ease-in-out 0.3s", as: .cubicBezier(x1: easeInOut.0, y1: easeInOut.1, x2: easeInOut.2, y2: easeInOut.3, duration: 0.3))
    parses(".easeInOut(duration: 0.3)", as: .cubicBezier(x1: easeInOut.0, y1: easeInOut.1, x2: easeInOut.2, y2: easeInOut.3, duration: 0.3))
    check("parse rejects garbage", SpecParser.parse("banana") == nil)
    check("parse rejects spring(0, 0.8)", SpecParser.parse("spring(0, 0.8)") == nil)
    check("parse rejects bezier x out of range", SpecParser.parse("cubic-bezier(2, 0, 0.5, 1) 300ms") == nil)

    for (r, z) in [(0.35, 0.8), (0.30, 0.8), (0.5, 0.3), (0.4, 0.95)] {
        let c = Curve.spring(response: r, dampingFraction: z)
        let wd = 2 * Double.pi / r * (1 - z * z).squareRoot()
        let expected = 1 + exp(-z * Double.pi / (1 - z * z).squareRoot())
        check("spring(\(r), \(z)) progress(0) == 0", c.progress(at: 0) == 0)
        check("spring(\(r), \(z)) tends to 1", near(c.progress(at: 20), 1, 1e-9))
        let peak = c.progress(at: Double.pi / wd)
        check("spring(\(r), \(z)) overshoot peak", near(peak, expected, 1e-6), "peak \(peak) expected \(expected)")
        var scanMax = 0.0
        for k in 0..<3000 { scanMax = max(scanMax, c.progress(at: Double(k) * 0.001)) }
        check("spring(\(r), \(z)) scan max <= analytic peak", scanMax <= expected + 1e-9 && near(scanMax, expected, 1e-4), "scan \(scanMax)")
    }
    let crit = Curve.spring(response: 0.35, dampingFraction: 1)
    let nearCrit = Curve.spring(response: 0.35, dampingFraction: 0.999999)
    check("spring critical matches limit of underdamped", near(crit.progress(at: 0.2), nearCrit.progress(at: 0.2), 1e-4))
    let over = Curve.spring(response: 0.35, dampingFraction: 1.5)
    var overMax = 0.0
    for k in 0..<3000 { overMax = max(overMax, over.progress(at: Double(k) * 0.001)) }
    check("spring overdamped monotone, no overshoot, tends to 1", overMax <= 1 + 1e-12 && near(over.progress(at: 20), 1, 1e-9) && over.progress(at: 0) == 0)
    for c in [Curve.spring(response: 0.35, dampingFraction: 0.8), .spring(response: 0.30, dampingFraction: 0.8)] {
        let s = c.settleTime
        check("settleTime \(c.description)", abs(1 - c.progress(at: s)) < 0.001 && abs(1 - c.progress(at: s - 0.002)) >= 0.001 - 1e-4, "settle \(s)s")
    }

    let lin = Curve.cubicBezier(x1: 0, y1: 0, x2: 1, y2: 1, duration: 0.4)
    var linErr = 0.0
    for k in 0...40 { let t = Double(k) * 0.01; linErr = max(linErr, abs(lin.progress(at: t) - t / 0.4)) }
    check("bezier 0,0,1,1 == t/duration", linErr < 1e-6, "max err \(linErr)")
    let easeCurve = Curve.cubicBezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, duration: 0.3)
    check("ease at half time ~ 0.8024", near(easeCurve.progress(at: 0.15), 0.8024, 1e-3), "\(easeCurve.progress(at: 0.15))")
    check("bezier endpoints", easeCurve.progress(at: 0) == 0 && easeCurve.progress(at: 0.3) == 1 && easeCurve.progress(at: 1) == 1)
    check("linear curve", near(Curve.linear(duration: 0.25).progress(at: 0.1), 0.4, 1e-12))

    check("binomial 12 of 12 == 1/4096", near(Session.binomialTail(correct: 12, of: 12), 1.0 / 4096, 1e-12))
    check("binomial 9 of 12 ~ 0.0730", near(Session.binomialTail(correct: 9, of: 12), 0.0730, 1e-4), "\(Session.binomialTail(correct: 9, of: 12))")
    check("binomial 6 of 12 ~ 0.6128", near(Session.binomialTail(correct: 6, of: 12), 0.6128, 1e-4), "\(Session.binomialTail(correct: 6, of: 12))")

    var trials = (0..<12).map { Trial(xIsA: $0 % 2 == 0, answer: $0 % 2 == 0 ? .a : .b) }
    trials[3].answer = .a
    var session = Session(trials: trials)
    check("session verdict 11 of 12", session.verdict.correct == 11 && session.verdict.valid == 12 && session.isComplete)
    check("session verdict text", session.verdict.text == "11 of 12, p = 0.003. You can tell.", session.verdict.text)
    session.trials[0].voided = true
    check("voided trial excluded from verdict", session.verdict.valid == 11 && session.verdict.correct == 10 && session.verdict.voided == 1)
    check("verdict text guessing", Session(trials: (0..<12).map { Trial(xIsA: true, answer: $0 < 7 ? .a : .b) }).verdict.text == "7 of 12, p = 0.387. That is what guessing looks like.")
    var rng = SystemRandomNumberGenerator()
    let fresh = Session(using: &rng)
    check("fresh session balanced, 12 trials", fresh.trials.count == 12 && fresh.trials.filter { $0.xIsA }.count == 6 && !fresh.isComplete)

    let interval = 1.0 / 60
    var log = FrameLog()
    for k in 0..<10 { log.frames.append(.init(target: Double(k) * interval, progress: 0)) }
    check("frame log: clean run has no drops", log.droppedFrameCount(refreshInterval: interval) == 0)
    log.frames.append(.init(target: 9 * interval + 2 * interval, progress: 0))
    log.frames.append(.init(target: 9 * interval + 3 * interval, progress: 0))
    check("frame log: one skipped frame flagged once", log.droppedFrameCount(refreshInterval: interval) == 1)
    check("frame log: 1.4x gap is not a drop", !FrameLog.isDropped(gap: 1.4 * interval, refreshInterval: interval) && FrameLog.isDropped(gap: 1.6 * interval, refreshInterval: interval))

    let same = GapAnalysis(a: .spring(response: 0.35, dampingFraction: 0.8), b: .spring(response: 0.35, dampingFraction: 0.8), frameInterval: interval, travel: 780)
    check("gap analysis identical curves -> 0", same.maxGapFraction == 0)
    let g = GapAnalysis(a: .spring(response: 0.35, dampingFraction: 0.8), b: .spring(response: 0.30, dampingFraction: 0.8), frameInterval: interval, travel: 780)
    check("gap analysis 0.35 vs 0.30 > 0", g.maxGapPoints > 1, String(format: "%.2f pt at %.0f ms", g.maxGapPoints, g.maxGapTime * 1000))

    print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
    exit(failures == 0 ? 0 : 1)
}

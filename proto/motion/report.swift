import Foundation

func fail(_ m: String) -> Never {
    FileHandle.standardError.write(Data((m + "\n").utf8))
    exit(1)
}

func springProgress(_ t: Double, response: Double, zeta: Double) -> Double {
    if t <= 0 { return 0 }
    let w0 = 2 * Double.pi / response
    if abs(zeta - 1) < 1e-6 { return 1 - exp(-w0 * t) * (1 + w0 * t) }
    if zeta < 1 {
        let wd = w0 * (1 - zeta * zeta).squareRoot()
        return 1 - exp(-zeta * w0 * t) * (cos(wd * t) + (zeta * w0 / wd) * sin(wd * t))
    }
    let wd = w0 * (zeta * zeta - 1).squareRoot()
    return 1 - exp(-zeta * w0 * t) * (cosh(wd * t) + (zeta * w0 / wd) * sinh(wd * t))
}

func cubicBezierY(_ x: Double, _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Double {
    if x <= 0 { return 0 }
    if x >= 1 { return 1 }
    func bez(_ u: Double, _ a: Double, _ b: Double) -> Double {
        let m = 1 - u
        return 3 * m * m * u * a + 3 * m * u * u * b + u * u * u
    }
    var lo = 0.0, hi = 1.0
    for _ in 0..<60 {
        let mid = 0.5 * (lo + hi)
        if bez(mid, x1, x2) < x { lo = mid } else { hi = mid }
    }
    return bez(0.5 * (lo + hi), y1, y2)
}

func fmt(_ x: Double, _ digits: Int = 3) -> String { String(format: "%.\(digits)f", x) }

struct Clip {
    var id: String
    var kind: String
    var mode: String
    var kv: [String: String]
    func d(_ k: String, _ def: Double) -> Double { kv[k].flatMap(Double.init) ?? def }
    var curve: String { kv["curve"] ?? "linear" }
    var start: Double { d("start", 0.5) }
    var fps: Int { Int(d("fps", 60)) }
    func truth(_ t: Double) -> Double {
        switch curve {
        case "spring": return springProgress(t - start, response: d("response", 0.5), zeta: d("damping", 0.8))
        case "bezier":
            let dur = d("dur", 0.35)
            return cubicBezierY((t - start) / dur, d("x1", 0), d("y1", 0), d("x2", 1), d("y2", 1))
        default:
            let dur = d("dur", 0.3)
            return min(max((t - start) / dur, 0), 1)
        }
    }
    var window: Double {
        curve == "spring" ? 1.0 : d("dur", 0.4) + 0.1
    }
    var label: String {
        switch curve {
        case "spring": return "\(kind) spring r=\(kv["response"]!) z=\(kv["damping"]!)"
        case "bezier": return "\(kind) bezier \(kv["x1"]!) \(kv["y1"]!) \(kv["x2"]!) \(kv["y2"]!) d=\(kv["dur"]!)"
        default: return "\(kind) linear d=\(kv["dur"]!)"
        }
    }
    var variant: String {
        var v: [String] = []
        if let f = kv["fps"] { v.append("\(f)fps") }
        if let s = kv["start"], s != "0.5" { v.append("start=\(s)") }
        if let b = kv["bitrate"] { v.append("\(Int(Double(b)! / 1000))kbps") }
        if let s = kv["scrim"] { v.append("scrim=\(s)") }
        if let d = kv["drop"] { v.append("drop=\(d)") }
        if let p = kv["probe"] { v.append("probe \(p)") }
        if let p = kv["panel"] { v.append("\(p) panel") }
        return v.isEmpty ? "" : " (" + v.joined(separator: ", ") + ")"
    }
}

let args = CommandLine.arguments
if args.count < 2 { fail("usage: report <outdir>") }
let dir = args[1]
guard let manifest = try? String(contentsOfFile: dir + "/manifest.txt", encoding: .utf8) else { fail("no manifest") }

var clips: [(Clip, [String: Any])] = []
for line in manifest.split(separator: "\n") {
    let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
    if parts.count < 4 { continue }
    var kv: [String: String] = [:]
    for tok in parts[3].split(separator: " ") {
        let p = tok.split(separator: "=", maxSplits: 1).map(String.init)
        if p.count == 2 { kv[p[0]] = p[1] }
    }
    let clip = Clip(id: parts[0], kind: parts[1], mode: parts[2], kv: kv)
    guard let data = FileManager.default.contents(atPath: "\(dir)/\(clip.id).json"),
          let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { fail("no result for clip \(clip.id)") }
    clips.append((clip, obj))
}

func num(_ d: [String: Any], _ k: String) -> Double { (d[k] as? NSNumber)?.doubleValue ?? .nan }

func fittedCurve(_ r: [String: Any], _ model: String) -> (Double) -> Double {
    let m = r[model] as! [String: Any]
    let t0 = num(m, "t0")
    switch model {
    case "spring":
        let resp = num(m, "response"), z = num(m, "dampingFraction")
        return { t in springProgress(t - t0, response: resp, zeta: z) }
    case "bezier":
        let dur = num(m, "duration")
        let x1 = num(m, "x1"), y1 = num(m, "y1"), x2 = num(m, "x2"), y2 = num(m, "y2")
        return { t in cubicBezierY((t - t0) / dur, x1, y1, x2, y2) }
    default:
        let dur = num(m, "duration")
        return { t in min(max((t - t0) / dur, 0), 1) }
    }
}

func maxDiff(_ clip: Clip, _ r: [String: Any], _ model: String) -> Double {
    let f = fittedCurve(r, model)
    var worst = 0.0
    let lo = clip.start - 0.05, hi = clip.start + clip.window
    for i in 0..<100 {
        let t = lo + (hi - lo) * Double(i) / 99
        worst = max(worst, abs(clip.truth(t) - f(t)))
    }
    return worst
}

print("### Truth versus recovered (spring parameters always taken from the spring fit)\n")
print("| # | clip | winner | family ok | start err (ms) | response fit | response err % | damping fit | damping err |")
print("|---|---|---|---|---|---|---|---|---|")
var springRows: [(Double, Double)] = []
for (c, r) in clips {
    let winner = r["winner"] as! String
    let ok = winner == c.curve ? "yes" : "NO"
    var startErr = ""
    var rf = "-", re = "-", df = "-", de = "-"
    if c.curve == "spring" {
        let s = r["spring"] as! [String: Any]
        startErr = fmt((num(s, "t0") - c.start) * 1000, 1)
        let tr = c.d("response", 0), td = c.d("damping", 0)
        let pe = (num(s, "response") - tr) / tr * 100
        let ae = num(s, "dampingFraction") - td
        rf = fmt(num(s, "response"), 4); re = fmt(pe, 2)
        df = fmt(num(s, "dampingFraction"), 4); de = fmt(ae, 4)
        if c.fps == 60 && c.mode != "opacity" && c.kv["bitrate"] == nil && c.kv["scrim"] == nil && c.kv["drop"] == nil && c.kv["probe"] == nil { springRows.append((pe, ae)) }
    } else {
        let w = r[winner] as! [String: Any]
        startErr = fmt((num(w, "t0") - c.start) * 1000, 1) + " (winner)"
    }
    print("| \(c.id) | \(c.label)\(c.variant) | \(winner) | \(ok) | \(startErr) | \(rf) | \(re) | \(df) | \(de) |")
}

print("\n### Fit quality, curve match and cost\n")
print("| # | frames | fps | travel | RMSE spring | RMSE bezier | RMSE linear | winner RMSE | max abs diff winner (100 pts) | max abs diff bezier fit (100 pts) | measure time (s) |")
print("|---|---|---|---|---|---|---|---|---|---|---|")
for (c, r) in clips {
    let winner = r["winner"] as! String
    let rs = num(r["spring"] as! [String: Any], "rmse")
    let rb = num(r["bezier"] as! [String: Any], "rmse")
    let rl = num(r["linear"] as! [String: Any], "rmse")
    let rw = num(r[winner] as! [String: Any], "rmse")
    let unit = (r["travel_unit"] as? String) ?? "px"
    print("| \(c.id) | \(Int(num(r, "frames"))) | \(fmt(num(r, "fps_median"), 1)) | \(fmt(num(r, "travel"), 3)) \(unit) | \(fmt(rs, 5)) | \(fmt(rb, 5)) | \(fmt(rl, 5)) | \(fmt(rw, 5)) | \(fmt(maxDiff(c, r, winner), 4)) | \(fmt(maxDiff(c, r, "bezier"), 4)) | \(fmt(num(r, "elapsed_s"), 2)) |")
}

print("\n### Non-spring clips: recovered parameters of the true family\n")
print("| # | clip | truth | recovered |")
print("|---|---|---|---|")
for (c, r) in clips where c.curve != "spring" {
    let m = r[c.curve] as! [String: Any]
    if c.curve == "bezier" {
        let truth = "(\(c.kv["x1"]!), \(c.kv["y1"]!), \(c.kv["x2"]!), \(c.kv["y2"]!)) dur \(c.kv["dur"]!) start \(fmt(c.start, 4))"
        let rec = "(\(fmt(num(m, "x1"), 3)), \(fmt(num(m, "y1"), 3)), \(fmt(num(m, "x2"), 3)), \(fmt(num(m, "y2"), 3))) dur \(fmt(num(m, "duration"), 4)) start \(fmt(num(m, "t0"), 4))"
        print("| \(c.id) | \(c.label)\(c.variant) | \(truth) | \(rec) |")
    } else {
        print("| \(c.id) | \(c.label)\(c.variant) | dur \(c.kv["dur"]!) start \(fmt(c.start, 4)) | dur \(fmt(num(m, "duration"), 4)) start \(fmt(num(m, "t0"), 4)) |")
    }
}

if !springRows.isEmpty {
    let worstR = springRows.map { abs($0.0) }.max()!
    let worstD = springRows.map { abs($0.1) }.max()!
    print("\nSpring clips at 60 fps, default bitrate, position and scale modes, no stress options: worst response error \(fmt(worstR, 2)) %, worst damping error \(fmt(worstD, 4)) (targets 3 % and 0.03).")
}

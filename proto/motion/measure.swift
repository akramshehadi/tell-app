import Foundation
import AVFoundation
import CoreGraphics
import CoreVideo
import ImageIO

func fail(_ m: String) -> Never {
    FileHandle.standardError.write(Data((m + "\n").utf8))
    exit(1)
}

func median(_ a: [Double]) -> Double {
    let s = a.sorted()
    let n = s.count
    if n == 0 { return 0 }
    return n % 2 == 1 ? s[n / 2] : 0.5 * (s[n / 2 - 1] + s[n / 2])
}

func mean(_ a: ArraySlice<Double>) -> Double { a.isEmpty ? 0 : a.reduce(0, +) / Double(a.count) }

func boxSmooth(_ a: [Double], _ r: Int) -> [Double] {
    let n = a.count
    return (0..<n).map { i in
        let lo = max(0, i - r), hi = min(n - 1, i + r)
        return mean(a[lo...hi])
    }
}

func rnd(_ x: Double) -> Double { (x * 1e6).rounded() / 1e6 }

func json(_ v: Any, _ depth: Int) -> String {
    let pad = String(repeating: "  ", count: depth + 1)
    switch v {
    case let d as [String: Any]:
        let items = d.keys.sorted().map { "\(pad)\"\($0)\": \(json(d[$0]!, depth + 1))" }
        return "{\n" + items.joined(separator: ",\n") + "\n" + String(repeating: "  ", count: depth) + "}"
    case let s as String: return "\"\(s)\""
    case let i as Int: return "\(i)"
    case let x as Double: return String(format: "%.6g", x)
    default: return "null"
    }
}

// MARK: decoding and sampling

struct Capture {
    var times: [Double] = []
    var profiles: [[Double]] = []
    var width = 0
    var height = 0
}

func capture(url: URL, from p0: (Double, Double), to p1: (Double, Double)) -> Capture {
    let asset = AVURLAsset(url: url)
    guard let track = asset.tracks(withMediaType: .video).first else { fail("no video track") }
    guard let reader = try? AVAssetReader(asset: asset) else { fail("cannot open reader") }
    let out = AVAssetReaderTrackOutput(track: track, outputSettings: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    ])
    reader.add(out)
    guard reader.startReading() else { fail("startReading failed: \(String(describing: reader.error))") }

    let dx = p1.0 - p0.0, dy = p1.1 - p0.1
    let length = (dx * dx + dy * dy).squareRoot()
    let n = Int(length.rounded(.down)) + 1
    let ux = dx / max(length, 1e-9), uy = dy / max(length, 1e-9)

    var cap = Capture()
    while let sb = out.copyNextSampleBuffer() {
        guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
        let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
        let bpr = CVPixelBufferGetBytesPerRow(pb)
        let base = CVPixelBufferGetBaseAddress(pb)!.assumingMemoryBound(to: UInt8.self)
        cap.width = w
        cap.height = h
        func luma(_ x: Int, _ y: Int) -> Double {
            let xi = min(max(x, 0), w - 1), yi = min(max(y, 0), h - 1)
            let px = base + yi * bpr + xi * 4
            return (0.114 * Double(px[0]) + 0.587 * Double(px[1]) + 0.299 * Double(px[2])) / 255.0
        }
        var prof = [Double](repeating: 0, count: n)
        for s in 0..<n {
            let x = p0.0 + ux * Double(s), y = p0.1 + uy * Double(s)
            let xf = x.rounded(.down), yf = y.rounded(.down)
            let fx = x - xf, fy = y - yf
            let xi = Int(xf), yi = Int(yf)
            let top = luma(xi, yi) * (1 - fx) + luma(xi + 1, yi) * fx
            let bot = luma(xi, yi + 1) * (1 - fx) + luma(xi + 1, yi + 1) * fx
            prof[s] = top * (1 - fy) + bot * fy
        }
        CVPixelBufferUnlockBaseAddress(pb, .readOnly)
        cap.times.append(t)
        cap.profiles.append(prof)
    }
    if reader.status == .failed { fail("decode failed: \(String(describing: reader.error))") }
    if cap.times.count < 10 { fail("too few frames: \(cap.times.count)") }
    return cap
}

// MARK: png output

func writePNG(_ rgb: [UInt8], width: Int, height: Int, path: String) {
    var rgba = [UInt8](repeating: 255, count: width * height * 4)
    for i in 0..<(width * height) {
        rgba[i * 4] = rgb[i * 3]
        rgba[i * 4 + 1] = rgb[i * 3 + 1]
        rgba[i * 4 + 2] = rgb[i * 3 + 2]
    }
    let provider = CGDataProvider(data: Data(rgba) as CFData)!
    let img = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                      provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, nil)
    if !CGImageDestinationFinalize(dest) { fail("png write failed: \(path)") }
}

struct Marks {
    var edgesPerFrame: [[Double]] = []
    var fitColumn: [Double] = []
}

func writeKymograph(_ profiles: [[Double]], prefix: String, marks: Marks?) {
    let frames = profiles.count
    let n = profiles[0].count
    let rep = max(1, 600 / frames)
    func render(overlay: Bool) -> [UInt8] {
        var rgb = [UInt8](repeating: 0, count: n * frames * rep * 3)
        for f in 0..<frames {
            for r in 0..<rep {
                let row = f * rep + r
                for s in 0..<n {
                    let g = UInt8(max(0, min(255, (profiles[f][s] * 255).rounded())))
                    let o = (row * n + s) * 3
                    rgb[o] = g; rgb[o + 1] = g; rgb[o + 2] = g
                }
                guard overlay, let m = marks else { continue }
                func dot(_ pos: Double, _ c: (UInt8, UInt8, UInt8)) {
                    let center = Int(pos.rounded())
                    for s in max(0, center - 1)...min(n - 1, center + 1) {
                        let o = (row * n + s) * 3
                        rgb[o] = c.0; rgb[o + 1] = c.1; rgb[o + 2] = c.2
                    }
                }
                if m.fitColumn.count == frames && m.fitColumn[f].isFinite { dot(m.fitColumn[f], (0, 255, 0)) }
                for e in m.edgesPerFrame[f] { dot(e, (255, 0, 0)) }
            }
        }
        return rgb
    }
    writePNG(render(overlay: false), width: n, height: frames * rep, path: prefix + "-kymo.png")
    if marks != nil {
        writePNG(render(overlay: true), width: n, height: frames * rep, path: prefix + "-kymo-overlay.png")
    }
}

// MARK: edge tracking

func interp(_ a: [Double], _ x: Double) -> Double {
    let i = Int(x.rounded(.down))
    let f = x - Double(i)
    let lo = a[min(max(i, 0), a.count - 1)], hi = a[min(max(i + 1, 0), a.count - 1)]
    return lo * (1 - f) + hi * f
}

struct SheetTrack {
    var edge: [Double]
    var flipped: Bool
    var finalEdge: Double
}

// The sheet is matched against a template taken from the last frame (sheet content just below its edge)
// and the first frame (background), so static text edges never compete with the moving edge.
func trackSheet(_ profiles: [[Double]]) -> SheetTrack {
    let n = profiles[0].count
    var first = profiles[0], last = profiles[profiles.count - 1]
    var diff = boxSmooth(zip(last, first).map { abs($0 - $1) }, 2)
    let k = max(3, n / 20)
    let flipped = mean(diff[(n - k)...]) > mean(diff[..<k])
    var profs = profiles
    if flipped {
        profs = profiles.map { Array($0.reversed()) }
        first.reverse(); last.reverse(); diff.reverse()
    }
    let dmax = diff.max()!
    guard let e1i = (0..<n).last(where: { diff[$0] > 0.3 * dmax }) else { fail("no moving element found between first and last frame") }

    var e1 = Double(e1i)
    let loLevel = mean(last[min(e1i + 4, n - 1)...min(e1i + 8, n - 1)])
    let hiLevel = mean(last[max(e1i - 8, 0)...max(e1i - 4, 0)])
    let mid = 0.5 * (loLevel + hiLevel)
    let sgn: Double = hiLevel > loLevel ? 1 : -1
    var s = min(e1i + 6, n - 1)
    while s > max(e1i - 6, 1) {
        let gHere = (last[s] - mid) * sgn, gPrev = (last[s - 1] - mid) * sgn
        if gHere < 0 && gPrev >= 0 {
            e1 = Double(s - 1) + gPrev / (gPrev - gHere)
            break
        }
        s -= 1
    }

    let below = 100.0, above = 40.0, blend = 3.0
    let depth = min(below, e1 - 1)
    func cost(_ f: [Double], _ e: Double) -> Double {
        let lo = max(0, Int((e - depth).rounded(.up))), hi = min(n - 1, Int((e + above).rounded(.down)))
        if hi < lo { return Double.infinity }
        var acc = 0.0
        let delta = e1 - e
        for s in lo...hi {
            let model: Double
            if e <= 0 {
                model = first[s]
            } else if Double(s) <= e + blend {
                model = interp(last, Double(s) + delta)
            } else {
                model = first[s]
            }
            let d = f[s] - model
            acc += d * d
        }
        return acc / Double(hi - lo + 1)
    }

    var edges: [Double] = []
    for f in profs {
        var best = 0, bestCost = Double.infinity
        for e in 0..<n {
            let c = cost(f, Double(e))
            if c < bestCost { bestCost = c; best = e }
        }
        if best == 0 { edges.append(0); continue }
        var a = Double(best) - 1, b = Double(best) + 1
        if best == n - 1 { b = Double(best) }
        let g = (5.0.squareRoot() - 1) / 2
        var c = b - g * (b - a), d = a + g * (b - a)
        var fc = cost(f, max(c, 0)), fd = cost(f, max(d, 0))
        for _ in 0..<24 {
            if fc < fd { b = d; d = c; fd = fc; c = b - g * (b - a); fc = cost(f, max(c, 0)) }
            else { a = c; c = d; fc = fd; d = a + g * (b - a); fd = cost(f, max(d, 0)) }
        }
        edges.append(max(0.5 * (a + b), 0))
    }
    return SheetTrack(edge: edges, flipped: flipped, finalEdge: e1)
}

// Follows the two opposite-sign edges of an element crossing the whole probe line, starting from the last frame.
func trackEdgePair(_ profiles: [[Double]]) -> [(Double, Double)] {
    let n = profiles[0].count
    func gradient(_ p: [Double]) -> [Double] {
        var sm = p
        for i in 1..<(n - 1) { sm[i] = 0.25 * p[i - 1] + 0.5 * p[i] + 0.25 * p[i + 1] }
        var g = [Double](repeating: 0, count: n)
        for i in 1..<(n - 1) { g[i] = 0.5 * (sm[i + 1] - sm[i - 1]) }
        return g
    }
    let grads = profiles.map(gradient)
    let lastG = grads[grads.count - 1]
    let gmax = lastG.map { abs($0) }.max()!
    let peaks = (2..<(n - 2)).filter {
        abs(lastG[$0]) > 0.25 * gmax && abs(lastG[$0]) >= abs(lastG[$0 - 1]) && abs(lastG[$0]) >= abs(lastG[$0 + 1])
    }
    var bestPair: (Int, Int)?
    var bestScore = 0.0
    for a in peaks {
        for b in peaks where b - a >= max(10, n / 5) && lastG[a] * lastG[b] < 0 {
            let score = min(abs(lastG[a]), abs(lastG[b]))
            if score > bestScore { bestScore = score; bestPair = (a, b) }
        }
    }
    guard let pair = bestPair else { fail("could not find a pair of element edges in the last frame") }
    let signs = (lastG[pair.0] > 0 ? 1.0 : -1.0, lastG[pair.1] > 0 ? 1.0 : -1.0)

    func refine(_ g: [Double], near center: Double, radius: Double, sign: Double) -> Double {
        let lo = max(2, Int((center - radius).rounded())), hi = min(n - 3, Int((center + radius).rounded()))
        var best = lo
        for s in lo...hi where sign * g[s] > sign * g[best] { best = s }
        let ym = sign * g[best - 1], y0 = sign * g[best], yp = sign * g[best + 1]
        let den = ym - 2 * y0 + yp
        let off = abs(den) < 1e-12 ? 0 : max(-0.5, min(0.5, 0.5 * (ym - yp) / den))
        return Double(best) + off
    }

    var result = [(Double, Double)](repeating: (0, 0), count: profiles.count)
    var a = Double(pair.0), b = Double(pair.1)
    var va = 0.0, vb = 0.0
    for f in stride(from: profiles.count - 1, through: 0, by: -1) {
        let na = refine(grads[f], near: a, radius: max(8, 2 * va + 5), sign: signs.0)
        let nb = refine(grads[f], near: b, radius: max(8, 2 * vb + 5), sign: signs.1)
        va = abs(na - a); vb = abs(nb - b)
        a = na; b = nb
        result[f] = (a, b)
    }
    return result
}

// MARK: plateaus

func plateau(_ v: [Double], fromEnd: Bool, tol: Double) -> (value: Double, count: Int) {
    let seq = fromEnd ? Array(v.reversed()) : v
    let ref = median(Array(seq[0..<min(5, seq.count)]))
    var count = 0
    while count < seq.count && abs(seq[count] - ref) <= tol { count += 1 }
    count = max(count, min(5, seq.count))
    return (median(Array(seq[0..<count])), count)
}

// MARK: models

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
    let cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx
    let cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by
    func sx(_ u: Double) -> Double { ((ax * u + bx) * u + cx) * u }
    func dsx(_ u: Double) -> Double { (3 * ax * u + 2 * bx) * u + cx }
    var u = x
    var solved = false
    for _ in 0..<8 {
        let err = sx(u) - x
        if abs(err) < 1e-9 { solved = true; break }
        let d = dsx(u)
        if abs(d) < 1e-6 { break }
        u -= err / d
    }
    if !solved || u < 0 || u > 1 {
        var lo = 0.0, hi = 1.0
        u = x
        for _ in 0..<50 {
            if sx(u) < x { lo = u } else { hi = u }
            u = 0.5 * (lo + hi)
        }
    }
    return ((ay * u + by) * u + cy) * u
}

struct Model {
    var name: String
    var lo: [Double]
    var hi: [Double]
    var steps: [Double]
    var starts: [[Double]]
    var curve: ([Double], Double) -> Double
}

func nelderMead(_ f: ([Double]) -> Double, start: [Double], steps: [Double], iterations: Int) -> ([Double], Double) {
    let n = start.count
    var pts = [start]
    for i in 0..<n { var p = start; p[i] += steps[i]; pts.append(p) }
    var vals = pts.map(f)
    for _ in 0..<iterations {
        let order = vals.indices.sorted { vals[$0] < vals[$1] }
        pts = order.map { pts[$0] }
        vals = order.map { vals[$0] }
        if vals[n] - vals[0] < 1e-13 { break }
        var centroid = [Double](repeating: 0, count: n)
        for i in 0..<n { for j in 0..<n { centroid[j] += pts[i][j] / Double(n) } }
        func along(_ c: Double) -> [Double] { (0..<n).map { centroid[$0] + c * (pts[n][$0] - centroid[$0]) } }
        let xr = along(-1), fr = f(xr)
        if fr < vals[0] {
            let xe = along(-2), fe = f(xe)
            if fe < fr { pts[n] = xe; vals[n] = fe } else { pts[n] = xr; vals[n] = fr }
        } else if fr < vals[n - 1] {
            pts[n] = xr; vals[n] = fr
        } else {
            let xc = fr < vals[n] ? along(-0.5) : along(0.5)
            let fc = f(xc)
            if fc < min(fr, vals[n]) {
                pts[n] = xc; vals[n] = fc
            } else {
                for i in 1...n {
                    pts[i] = (0..<n).map { pts[0][$0] + 0.5 * (pts[i][$0] - pts[0][$0]) }
                    vals[i] = f(pts[i])
                }
            }
        }
    }
    let b = vals.indices.min { vals[$0] < vals[$1] }!
    return (pts[b], vals[b])
}

func fitModel(_ m: Model, t: [Double], u: [Double]) -> (params: [Double], rmse: Double) {
    func clamped(_ x: [Double]) -> ([Double], Double) {
        var c = x
        var pen = 0.0
        for i in x.indices {
            if x[i] < m.lo[i] { pen += (m.lo[i] - x[i]) * (m.lo[i] - x[i]); c[i] = m.lo[i] }
            if x[i] > m.hi[i] { pen += (x[i] - m.hi[i]) * (x[i] - m.hi[i]); c[i] = m.hi[i] }
        }
        return (c, pen)
    }
    func cost(_ x: [Double]) -> Double {
        let (c, pen) = clamped(x)
        var acc = 0.0
        for i in t.indices {
            let d = u[i] - m.curve(c, t[i])
            acc += d * d
        }
        return (acc / Double(t.count)).squareRoot() + 10 * pen
    }
    var best: [Double] = m.starts[0]
    var bestCost = Double.infinity
    for s in m.starts {
        var x = s
        var steps = m.steps
        var c = Double.infinity
        for _ in 0..<4 {
            (x, c) = nelderMead(cost, start: clamped(x).0, steps: steps, iterations: 800)
            steps = steps.map { $0 * 0.5 }
        }
        if c < bestCost { bestCost = c; best = x }
    }
    var steps = m.steps.map { $0 * 0.1 }
    for _ in 0..<6 {
        (best, bestCost) = nelderMead(cost, start: clamped(best).0, steps: steps, iterations: 1500)
        steps = steps.map { $0 * 0.5 }
    }
    return (clamped(best).0, bestCost)
}

func buildModels(t: [Double], u: [Double]) -> [Model] {
    let tLast = t[t.count - 1]
    let t0g = (t.indices.last { u[$0] < 0.02 }.map { t[$0] }) ?? t[0]
    let t0 = t0g - 0.01
    var spring: [[Double]] = []
    for r in [0.2, 0.35, 0.5, 0.75, 1.1] {
        for z in [0.25, 0.5, 0.75, 1.0, 1.4] { spring.append([t0, r, z]) }
    }
    var bez: [[Double]] = []
    let shapes: [[Double]] = [
        [0.25, 0.1, 0.25, 1.0], [0.42, 0, 0.58, 1], [0, 0, 0.58, 1], [0.42, 0, 1, 1],
        [0.33, 0.33, 0.66, 0.66], [0.3, 1.3, 0.5, 1.0], [0.2, 1.0, 0.3, 1.0], [0.15, 0.8, 0.3, 1.2],
    ]
    for sh in shapes { for d in [0.15, 0.3, 0.5, 0.8, 1.2] { bez.append([t0] + [d] + sh) } }
    let lin = [0.1, 0.2, 0.4, 0.8].map { [t0, $0] }
    return [
        Model(name: "spring", lo: [t[0] - 0.2, 0.05, 0.05], hi: [tLast, 3, 4], steps: [0.02, 0.05, 0.1], starts: spring,
              curve: { p, tt in springProgress(tt - p[0], response: p[1], zeta: p[2]) }),
        Model(name: "bezier", lo: [t[0] - 0.2, 0.03, 0, -1.5, 0, -1.5], hi: [tLast, 3, 1, 3, 1, 3],
              steps: [0.02, 0.05, 0.1, 0.2, 0.1, 0.2], starts: bez,
              curve: { p, tt in
                  let s = (tt - p[0]) / p[1]
                  return s <= 0 ? 0 : (s >= 1 ? 1 : cubicBezierY(s, p[2], p[3], p[4], p[5]))
              }),
        Model(name: "linear", lo: [t[0] - 0.2, 0.02], hi: [tLast, 3], steps: [0.02, 0.05], starts: lin,
              curve: { p, tt in
                  let s = (tt - p[0]) / p[1]
                  return s <= 0 ? 0 : (s >= 1 ? 1 : s)
              }),
    ]
}

// MARK: main

let clock = Date()
let args = CommandLine.arguments
if args.count < 7 { fail("usage: measure <in.mov> <x0> <y0> <x1> <y1> <position|scale|opacity> [outprefix]") }
let inURL = URL(fileURLWithPath: args[1])
guard let x0 = Double(args[2]), let y0 = Double(args[3]), let x1 = Double(args[4]), let y1 = Double(args[5]) else { fail("bad coordinates") }
let mode = args[6]
let prefix = args.count > 7 ? args[7] : "out"

let cap = capture(url: inURL, from: (x0, y0), to: (x1, y1))
let tZero = cap.times[0]
let times = cap.times.map { $0 - tZero }
let frames = times.count
var dts: [Double] = []
for i in 1..<frames { dts.append(times[i] - times[i - 1]) }
let fpsMedian = 1 / median(dts)

var values: [Double] = []
var marks: Marks?
var sheetFlipped = false
switch mode {
case "position":
    let tr = trackSheet(cap.profiles)
    values = tr.edge
    sheetFlipped = tr.flipped
    let n = cap.profiles[0].count
    marks = Marks(edgesPerFrame: tr.edge.map { [tr.flipped ? Double(n - 1) - $0 : $0] }, fitColumn: [])
case "scale":
    let pairs = trackEdgePair(cap.profiles)
    values = pairs.map { $0.1 - $0.0 }
    marks = Marks(edgesPerFrame: pairs.map { [$0.0, $0.1] }, fitColumn: [])
case "opacity":
    values = cap.profiles.map { mean($0[...]) }
default:
    fail("unknown mode \(mode)")
}

let range = (values.max() ?? 0) - (values.min() ?? 0)
if range < 1e-9 { fail("measured quantity does not change; check the probe line") }
func noiseSigma(_ a: [Double]) -> Double {
    let steps = (1..<a.count).map { a[$0] - a[$0 - 1] }
    let m = median(steps)
    return 1.4826 * median(steps.map { abs($0 - m) }) / 2.0.squareRoot()
}
let sigma = max(noiseSigma(Array(values.prefix(10))), noiseSigma(Array(values.suffix(max(10, frames / 5)))))
let tol = max(0.004 * range, 4 * sigma)
let startPlateau = plateau(values, fromEnd: false, tol: tol)
let endPlateau = plateau(values, fromEnd: true, tol: tol)
let vStart = startPlateau.value, vEnd = endPlateau.value
let u = values.map { ($0 - vStart) / (vEnd - vStart) }

let models = buildModels(t: times, u: u)
var fits: [(model: Model, params: [Double], rmse: Double)] = []
for m in models {
    let r = fitModel(m, t: times, u: u)
    fits.append((m, r.params, r.rmse))
}

let rmseFloor = 0.0005
var winner = 2
for idx in [0, 1] {
    let simpler = fits[winner].rmse
    if fits[idx].rmse < 0.8 * simpler && simpler - fits[idx].rmse > rmseFloor { winner = idx }
}

if mode == "position", var mk = marks {
    let n = cap.profiles[0].count
    let w = fits[winner]
    mk.fitColumn = times.map { t in
        let v = vStart + (vEnd - vStart) * w.model.curve(w.params, t)
        return sheetFlipped ? Double(n - 1) - v : v
    }
    marks = mk
}
writeKymograph(cap.profiles, prefix: prefix, marks: marks)

var csv = "t,value,u\n"
for i in 0..<frames { csv += "\(rnd(times[i])),\(rnd(values[i])),\(rnd(u[i]))\n" }
try! csv.write(toFile: prefix + "-samples.csv", atomically: true, encoding: .utf8)

func modelJSON(_ i: Int) -> [String: Any] {
    let f = fits[i]
    let p = f.params
    switch f.model.name {
    case "spring": return ["t0": rnd(p[0]), "response": rnd(p[1]), "dampingFraction": rnd(p[2]), "rmse": rnd(f.rmse)]
    case "bezier": return ["t0": rnd(p[0]), "duration": rnd(p[1]), "x1": rnd(p[2]), "y1": rnd(p[3]), "x2": rnd(p[4]), "y2": rnd(p[5]), "rmse": rnd(f.rmse)]
    default: return ["t0": rnd(p[0]), "duration": rnd(p[1]), "rmse": rnd(f.rmse)]
    }
}

let result: [String: Any] = [
    "file": inURL.lastPathComponent,
    "mode": mode,
    "frames": frames,
    "fps_median": rnd(fpsMedian),
    "start_time": rnd(fits[winner].params[0]),
    "travel": rnd(abs(vEnd - vStart)),
    "travel_unit": mode == "opacity" ? "luma" : "px",
    "start_plateau_frames": startPlateau.count,
    "end_plateau_frames": endPlateau.count,
    "max_u": rnd(u.max() ?? 0),
    "spring": modelJSON(0),
    "bezier": modelJSON(1),
    "linear": modelJSON(2),
    "winner": fits[winner].model.name,
    "elapsed_s": rnd(Date().timeIntervalSince(clock)),
]
print(json(result, 0))

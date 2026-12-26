// Sprout: character-level GPT trained from scratch with MetalPerformanceShadersGraph.
// Single file, no third-party packages.
//
// Build: swiftc -O -module-cache-path "$TMPDIR/mc" train.swift -o train
// Run:   ./train --layers 4 --heads 4 --dim 128 --ctx 128 --batch 32 --seconds 120
//
// Design notes
//  * byte vocab (256); token embedding is TIED with the output head (logits = h @ wte^T)
//  * learned position embeddings; pre-norm blocks; causal MHA; 4x GELU (tanh approx) MLP; no linear biases
//  * params / Adam moments live as MPSGraph variables inside the training graph; the whole
//    forward + autodiff backward + clip + AdamW update is ONE graph run per step
//  * sampling uses a separate batch-1 inference graph whose weights are placeholders fed from an
//    "export" run of the training graph (reads the variables)

import Foundation
import Metal
import MetalPerformanceShaders
import MetalPerformanceShadersGraph

// MARK: - args

struct Config {
    var layers = 4, heads = 4, dim = 128, ctx = 128, batch = 32
    var lr: Float = 1e-3
    var steps = 1_000_000
    var seconds: Double = 0
    var sampleEvery = 500
    var logEvery = 50
    var warmup = 100
    var corpus = "corpus/man.txt"
    var seed: UInt64 = 1234
    var wd: Float = 0.01
    var clip: Float = 1.0
    var sampleLen = 200
    var temp: Float = 0.8
}

func parseArgs() -> Config {
    var c = Config()
    var a = Array(CommandLine.arguments.dropFirst())
    func next(_ f: String) -> String {
        guard !a.isEmpty else { fatalError("missing value for \(f)") }
        return a.removeFirst()
    }
    while !a.isEmpty {
        let f = a.removeFirst()
        switch f {
        case "--layers": c.layers = Int(next(f))!
        case "--heads": c.heads = Int(next(f))!
        case "--dim": c.dim = Int(next(f))!
        case "--ctx": c.ctx = Int(next(f))!
        case "--batch": c.batch = Int(next(f))!
        case "--lr": c.lr = Float(next(f))!
        case "--steps": c.steps = Int(next(f))!
        case "--seconds": c.seconds = Double(next(f))!
        case "--sample-every": c.sampleEvery = Int(next(f))!
        case "--log-every": c.logEvery = Int(next(f))!
        case "--warmup": c.warmup = Int(next(f))!
        case "--corpus": c.corpus = next(f)
        case "--seed": c.seed = UInt64(next(f))!
        case "--wd": c.wd = Float(next(f))!
        case "--clip": c.clip = Float(next(f))!
        case "--sample-len": c.sampleLen = Int(next(f))!
        case "--temp": c.temp = Float(next(f))!
        default: fatalError("unknown flag \(f)")
        }
    }
    return c
}

// MARK: - utils

func rssMB() -> Double {
    var info = mach_task_basic_info()
    var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
    let kr = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
        }
    }
    return kr == KERN_SUCCESS ? Double(info.resident_size) / 1_048_576 : -1
}

func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }

struct RNG {  // splitmix64 + helpers
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func uniform() -> Float { Float(next() >> 40) / Float(1 << 24) }
    mutating func normal() -> Float {
        let u1 = max(uniform(), 1e-7), u2 = uniform()
        return (-2 * log(u1)).squareRoot() * cos(2 * .pi * u2)
    }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

func shp(_ a: [Int]) -> [NSNumber] { a.map { NSNumber(value: $0) } }

// MARK: - graph building blocks

typealias T = MPSGraphTensor

struct ParamSpec {
    let name: String
    let shape: [Int]
    let kind: Kind
    enum Kind { case normal(Float), ones, zeros }
    var decay: Bool { if case .normal = kind { return true } else { return false } }
    var count: Int { shape.reduce(1, *) }
}

func paramSpecs(_ c: Config) -> [ParamSpec] {
    let D = c.dim
    let inner = c.heads * (c.dim / c.heads)  // dim need not divide by heads (e.g. 256/6 -> 6*42=252)
    let std: Float = 0.02
    let pstd = std / Float(2 * c.layers).squareRoot()
    var p: [ParamSpec] = [
        .init(name: "wte", shape: [256, D], kind: .normal(std)),
        .init(name: "wpe", shape: [c.ctx, D], kind: .normal(std)),
    ]
    for l in 0..<c.layers {
        p += [
            .init(name: "l\(l).ln1.g", shape: [D], kind: .ones),
            .init(name: "l\(l).ln1.b", shape: [D], kind: .zeros),
            .init(name: "l\(l).qkv", shape: [D, 3 * inner], kind: .normal(std)),
            .init(name: "l\(l).proj", shape: [inner, D], kind: .normal(pstd)),
            .init(name: "l\(l).ln2.g", shape: [D], kind: .ones),
            .init(name: "l\(l).ln2.b", shape: [D], kind: .zeros),
            .init(name: "l\(l).fc1", shape: [D, 4 * D], kind: .normal(std)),
            .init(name: "l\(l).fc2", shape: [4 * D, D], kind: .normal(pstd)),
        ]
    }
    p += [
        .init(name: "lnf.g", shape: [D], kind: .ones),
        .init(name: "lnf.b", shape: [D], kind: .zeros),
    ]
    return p
}

func initialData(_ s: ParamSpec, rng: inout RNG) -> Data {
    var v = [Float](repeating: 0, count: s.count)
    switch s.kind {
    case .ones: for i in 0..<v.count { v[i] = 1 }
    case .zeros: break
    case .normal(let sd): for i in 0..<v.count { v[i] = rng.normal() * sd }
    }
    return v.withUnsafeBufferPointer { Data(buffer: $0) }
}

/// Builds the forward pass. `P` maps param name -> tensor (variable or placeholder).
/// tokens: int32 [B, T]. Returns logits [B*T, 256].
func forward(_ g: MPSGraph, _ c: Config, _ P: [String: T], tokens: T, B: Int, Tn: Int) -> T {
    let D = c.dim, H = c.heads, hd = c.dim / c.heads
    let inner = H * hd
    let f32 = MPSDataType.float32

    func matmul(_ a: T, _ b: T) -> T { g.matrixMultiplication(primary: a, secondary: b, name: nil) }
    func layerNorm(_ x: T, _ gm: T, _ bt: T) -> T {
        let mean = g.mean(of: x, axes: [-1], name: nil)
        let xc = g.subtraction(x, mean, name: nil)
        let variance = g.mean(of: g.square(with: xc, name: nil), axes: [-1], name: nil)
        let eps = g.constant(1e-5, dataType: f32)
        let inv = g.reciprocalSquareRoot(g.addition(variance, eps, name: nil), name: nil)
        return g.addition(g.multiplication(g.multiplication(xc, inv, name: nil), gm, name: nil), bt, name: nil)
    }
    func gelu(_ x: T) -> T {  // tanh approximation
        let x3 = g.multiplication(x, g.square(with: x, name: nil), name: nil)
        let arg = g.multiplication(
            g.addition(x, g.multiplication(x3, g.constant(0.044715, dataType: f32), name: nil), name: nil),
            g.constant(0.7978845608, dataType: f32), name: nil)
        let t = g.tanh(with: arg, name: nil)
        let onePlus = g.addition(t, g.constant(1, dataType: f32), name: nil)
        return g.multiplication(g.multiplication(x, onePlus, name: nil), g.constant(0.5, dataType: f32), name: nil)
    }

    // embeddings: one-hot matmul (256 wide) avoids gather/scatter gradient questions
    let flatTok = g.reshape(tokens, shape: shp([B * Tn]), name: nil)
    let oh = g.oneHot(withIndicesTensor: flatTok, depth: 256, axis: 1, dataType: f32, onValue: 1, offValue: 0, name: nil)
    let te = g.reshape(matmul(oh, P["wte"]!), shape: shp([B, Tn, D]), name: nil)
    var x = g.reshape(g.addition(te, g.reshape(P["wpe"]!, shape: shp([1, Tn, D]), name: nil), name: nil),
                      shape: shp([B * Tn, D]), name: nil)

    // causal additive mask [1,1,T,T]
    var maskV = [Float](repeating: 0, count: Tn * Tn)
    for i in 0..<Tn { for j in (i + 1)..<max(Tn, i + 1) { maskV[i * Tn + j] = -1e9 } }
    let mask = g.constant(maskV.withUnsafeBufferPointer { Data(buffer: $0) }, shape: shp([1, 1, Tn, Tn]), dataType: f32)
    let scale = g.constant(1.0 / Double(hd).squareRoot(), dataType: f32)

    for l in 0..<c.layers {
        let p = "l\(l)."
        // attention
        let h = layerNorm(x, P[p + "ln1.g"]!, P[p + "ln1.b"]!)
        let qkv = g.reshape(matmul(h, P[p + "qkv"]!), shape: shp([B, Tn, 3, H, hd]), name: nil)
        func part(_ i: Int) -> T {  // -> [B,H,T,hd]
            let s = g.sliceTensor(qkv, dimension: 2, start: i, length: 1, name: nil)
            let r = g.reshape(s, shape: shp([B, Tn, H, hd]), name: nil)
            return g.transpose(r, permutation: shp([0, 2, 1, 3]), name: nil)
        }
        let q = part(0), k = part(1), v = part(2)
        let kT = g.transpose(k, permutation: shp([0, 1, 3, 2]), name: nil)
        var sc = g.multiplication(matmul(q, kT), scale, name: nil)
        sc = g.addition(sc, mask, name: nil)
        let att = g.softMax(with: sc, axis: -1, name: nil)
        let o = matmul(att, v)  // [B,H,T,hd]
        let oT = g.reshape(g.transpose(o, permutation: shp([0, 2, 1, 3]), name: nil), shape: shp([B * Tn, inner]), name: nil)
        x = g.addition(x, matmul(oT, P[p + "proj"]!), name: nil)
        // mlp
        let h2 = layerNorm(x, P[p + "ln2.g"]!, P[p + "ln2.b"]!)
        let m = matmul(gelu(matmul(h2, P[p + "fc1"]!)), P[p + "fc2"]!)
        x = g.addition(x, m, name: nil)
    }
    let xf = layerNorm(x, P["lnf.g"]!, P["lnf.b"]!)
    let wteT = g.transpose(P["wte"]!, permutation: shp([1, 0]), name: nil)
    return matmul(xf, wteT)  // tied head: [B*T, 256]
}

// MARK: - training graph

final class Trainer {
    let c: Config
    let dev: MTLDevice
    let queue: MTLCommandQueue
    let gdev: MPSGraphDevice
    let g = MPSGraph()
    let specs: [ParamSpec]
    var vars: [T] = []
    var tokPH: T!, tgtPH: T!, lrPH: T!, wdPH: T!
    var loss: T!
    var updateOps: [MPSGraphOperation] = []
    var exportReads: [T] = []

    init(_ c: Config) {
        self.c = c
        dev = MTLCreateSystemDefaultDevice()!
        queue = dev.makeCommandQueue()!
        gdev = MPSGraphDevice(mtlDevice: dev)
        specs = paramSpecs(c)
        var rng = RNG(s: c.seed)
        let f32 = MPSDataType.float32
        var P: [String: T] = [:]
        for s in specs {
            let v = g.variable(with: initialData(s, rng: &rng), shape: shp(s.shape), dataType: f32, name: s.name)
            vars.append(v)
            P[s.name] = v
        }
        let B = c.batch, Tn = c.ctx
        tokPH = g.placeholder(shape: shp([B, Tn]), dataType: .int32, name: "tok")
        tgtPH = g.placeholder(shape: shp([B * Tn]), dataType: .int32, name: "tgt")
        lrPH = g.placeholder(shape: shp([1]), dataType: f32, name: "lr")
        wdPH = g.placeholder(shape: shp([1]), dataType: f32, name: "wd")
        let beta1PH = g.placeholder(shape: shp([1]), dataType: f32, name: "b1")  // unused, kept simple
        _ = beta1PH

        let logits = forward(g, c, P, tokens: tokPH, B: B, Tn: Tn)
        let labels = g.oneHot(withIndicesTensor: tgtPH, depth: 256, axis: 1, dataType: f32, onValue: 1, offValue: 0, name: nil)
        let ce = g.softMaxCrossEntropy(logits, labels: labels, axis: 1, reuctionType: .mean, name: nil)
        loss = g.reshape(ce, shape: shp([1]), name: nil)

        let grads = g.gradients(of: loss, with: vars, name: nil)
        // global grad-norm clip
        var sq: T = g.constant(0, dataType: f32)
        for v in vars {
            let gr = grads[v]!
            sq = g.addition(sq, g.reductionSum(with: g.square(with: gr, name: nil), axes: shp(Array(0..<v.shape!.count)), name: nil), name: nil)
        }
        let gnorm = g.squareRoot(with: g.reshape(sq, shape: shp([1]), name: nil), name: nil)
        let clipScale = g.minimum(
            g.constant(1, dataType: f32),
            g.division(g.constant(Double(c.clip), dataType: f32), g.addition(gnorm, g.constant(1e-6, dataType: f32), name: nil), name: nil),
            name: nil)

        let b1 = 0.9, b2 = 0.95, eps = 1e-8
        var newVals: [(T, T)] = []  // (variable, new value)
        for (i, s) in specs.enumerated() {
            let p = vars[i]
            let m = g.variable(with: Data(count: s.count * 4), shape: shp(s.shape), dataType: f32, name: s.name + ".m")
            let vv = g.variable(with: Data(count: s.count * 4), shape: shp(s.shape), dataType: f32, name: s.name + ".v")
            let gr = g.multiplication(grads[p]!, clipScale, name: nil)
            let mN = g.addition(g.multiplication(m, g.constant(b1, dataType: f32), name: nil),
                                g.multiplication(gr, g.constant(1 - b1, dataType: f32), name: nil), name: nil)
            let vN = g.addition(g.multiplication(vv, g.constant(b2, dataType: f32), name: nil),
                                g.multiplication(g.square(with: gr, name: nil), g.constant(1 - b2, dataType: f32), name: nil), name: nil)
            // lrPH already includes Adam bias correction: lr * sqrt(1-b2^t)/(1-b1^t)
            let denom = g.addition(g.squareRoot(with: vN, name: nil), g.constant(eps, dataType: f32), name: nil)
            let upd = g.multiplication(g.division(mN, denom, name: nil), lrPH, name: nil)
            var pN = g.subtraction(p, upd, name: nil)
            if s.decay { pN = g.subtraction(pN, g.multiplication(p, wdPH, name: nil), name: nil) }  // wdPH = lr*wd
            newVals += [(p, pN), (m, mN), (vv, vN)]
        }
        // all assigns wait until every new value (and the loss) has been computed
        let deps = newVals.map { $0.1.operation } + [loss.operation]
        var assignOps: [MPSGraphOperation] = []
        _ = g.controlDependency(with: deps, dependentBlock: { [g] in
            for nv in newVals { assignOps.append(g.assign(nv.0, tensor: nv.1, name: nil)) }
            return []
        }, name: nil)
        updateOps = assignOps
        exportReads = vars.map { g.read($0, name: nil) }
    }

    func tensorData(_ a: [Int32], _ shape: [Int]) -> MPSGraphTensorData {
        let d = a.withUnsafeBufferPointer { Data(buffer: $0) }
        return MPSGraphTensorData(device: gdev, data: d, shape: shp(shape), dataType: .int32)
    }
    func scalarData(_ x: Float) -> MPSGraphTensorData {
        let d = [x].withUnsafeBufferPointer { Data(buffer: $0) }
        return MPSGraphTensorData(device: gdev, data: d, shape: shp([1]), dataType: .float32)
    }

    /// One optimizer step. Returns loss.
    func step(tokens: [Int32], targets: [Int32], lr: Float, wd: Float) -> Float {
        let feeds: [T: MPSGraphTensorData] = [
            tokPH: tensorData(tokens, [c.batch, c.ctx]),
            tgtPH: tensorData(targets, [c.batch * c.ctx]),
            lrPH: scalarData(lr),
            wdPH: scalarData(wd),
        ]
        // autoreleasepool: this runs on the main thread with no run loop, so without it every
        // autoreleased MPSGraph result/buffer accumulates forever (observed ~1.1 MB/step leak)
        return autoreleasepool {
            let r = g.run(with: queue, feeds: feeds, targetTensors: [loss], targetOperations: updateOps)
            var out: Float = 0
            r[loss]!.mpsndarray().readBytes(&out, strideBytes: nil)
            return out
        }
    }

    func exportWeights() -> [MPSGraphTensorData] {
        let r = g.run(with: queue, feeds: [:], targetTensors: exportReads, targetOperations: nil)
        return exportReads.map { r[$0]! }
    }
}

// MARK: - inference graph (batch 1, weights are placeholders)

final class Inference {
    let c: Config
    let g = MPSGraph()
    let ph: [T]
    let tokPH: T
    let logits: T
    let gdev: MPSGraphDevice
    let queue: MTLCommandQueue
    init(_ c: Config, specs: [ParamSpec], gdev: MPSGraphDevice, queue: MTLCommandQueue) {
        self.c = c; self.gdev = gdev; self.queue = queue
        var P: [String: T] = [:]
        var list: [T] = []
        for s in specs {
            let p = g.placeholder(shape: shp(s.shape), dataType: .float32, name: s.name)
            P[s.name] = p; list.append(p)
        }
        ph = list
        tokPH = g.placeholder(shape: shp([1, c.ctx]), dataType: .int32, name: "tok")
        logits = forward(g, c, P, tokens: tokPH, B: 1, Tn: c.ctx)
    }

    /// Returns logits [ctx*256] for a window of exactly ctx tokens.
    func run(weights: [MPSGraphTensorData], window: [Int32]) -> [Float] {
        var feeds: [T: MPSGraphTensorData] = [:]
        for (i, w) in weights.enumerated() { feeds[ph[i]] = w }
        let d = window.withUnsafeBufferPointer { Data(buffer: $0) }
        feeds[tokPH] = MPSGraphTensorData(device: gdev, data: d, shape: shp([1, c.ctx]), dataType: .int32)
        return autoreleasepool {
            let r = g.run(with: queue, feeds: feeds, targetTensors: [logits], targetOperations: nil)
            var out = [Float](repeating: 0, count: c.ctx * 256)
            r[logits]!.mpsndarray().readBytes(&out, strideBytes: nil)
            return out
        }
    }

    func sample(weights: [MPSGraphTensorData], prompt: [UInt8], n: Int, temp: Float, rng: inout RNG) -> String {
        var toks = prompt.map { Int32($0) }
        var outBytes: [UInt8] = []
        let Tn = c.ctx
        for _ in 0..<n {
            var win = Array(toks.suffix(Tn))
            let pos = win.count - 1
            if win.count < Tn { win += [Int32](repeating: 0, count: Tn - win.count) }  // causal: right pad is harmless
            let lg = run(weights: weights, window: win)
            var row = Array(lg[(pos * 256)..<((pos + 1) * 256)])
            let mx = row.max()!
            var sum: Float = 0
            for i in 0..<256 { row[i] = exp((row[i] - mx) / temp); sum += row[i] }
            var r = rng.uniform() * sum
            var pick = 255
            for i in 0..<256 { r -= row[i]; if r <= 0 { pick = i; break } }
            toks.append(Int32(pick))
            outBytes.append(UInt8(pick))
        }
        return String(decoding: outBytes, as: UTF8.self)
    }

    /// Mean cross-entropy over `windows` random validation windows (all T positions each).
    func valLoss(weights: [MPSGraphTensorData], data: [UInt8], range: Range<Int>, windows: Int, rng: inout RNG) -> Float {
        var tot: Double = 0, cnt = 0
        let Tn = c.ctx
        for _ in 0..<windows {
            let s = range.lowerBound + rng.int(range.count - Tn - 1)
            let win = (0..<Tn).map { Int32(data[s + $0]) }
            let lg = run(weights: weights, window: win)
            for t in 0..<Tn {
                let y = Int(data[s + t + 1])
                var mx: Float = -.infinity
                for i in 0..<256 { mx = max(mx, lg[t * 256 + i]) }
                var sum: Double = 0
                for i in 0..<256 { sum += Double(exp(lg[t * 256 + i] - mx)) }
                tot += Double(log(sum)) + Double(mx - lg[t * 256 + y])
                cnt += 1
            }
        }
        return Float(tot / Double(cnt))
    }
}

// MARK: - main

setvbuf(stdout, nil, _IOLBF, 0)
let cfg = parseArgs()
guard MTLCreateSystemDefaultDevice() != nil else { fatalError("no Metal device (sandbox?)") }
let corpusData = [UInt8](try! Data(contentsOf: URL(fileURLWithPath: cfg.corpus)))
let nTrain = Int(Double(corpusData.count) * 0.95)
let trainRange = 0..<nTrain, valRange = nTrain..<corpusData.count

let rss0 = rssMB()
let tBuild0 = now()
let tr = Trainer(cfg)
let nParams = tr.specs.reduce(0) { $0 + $1.count }
let inf = Inference(cfg, specs: tr.specs, gdev: tr.gdev, queue: tr.queue)
print("config: layers=\(cfg.layers) heads=\(cfg.heads) dim=\(cfg.dim) ctx=\(cfg.ctx) batch=\(cfg.batch) lr=\(cfg.lr) seconds=\(cfg.seconds) steps=\(cfg.steps)")
print("params: \(nParams) (\(String(format: "%.2f", Double(nParams) / 1e6))M), tied head, corpus \(corpusData.count) bytes (train \(nTrain))")
print(String(format: "RSS at start: %.0f MB", rss0))

var rng = RNG(s: cfg.seed &+ 99)
let prompt = Array("DESCRIPTION\n     The ".utf8)
var sampleRng = RNG(s: 4242)

func batch() -> ([Int32], [Int32]) {
    let B = cfg.batch, Tn = cfg.ctx
    var x = [Int32](repeating: 0, count: B * Tn), y = x
    for b in 0..<B {
        let s = rng.int(nTrain - Tn - 1)
        for t in 0..<Tn {
            x[b * Tn + t] = Int32(corpusData[s + t])
            y[b * Tn + t] = Int32(corpusData[s + t + 1])
        }
    }
    return (x, y)
}

func lrAt(step: Int, frac: Double) -> Float {
    let warm = min(1.0, Double(step + 1) / Double(max(cfg.warmup, 1)))
    var decay = 1.0
    if cfg.seconds > 0 { decay = 0.1 + 0.9 * 0.5 * (1 + cos(Double.pi * min(frac, 1))) }  // time-based cosine to 10%
    return cfg.lr * Float(warm * decay)
}

func doSample(tag: String) {
    let t0 = now()
    let w = tr.exportWeights()
    let t1 = now()
    let s = inf.sample(weights: w, prompt: prompt, n: cfg.sampleLen, temp: cfg.temp, rng: &sampleRng)
    let t2 = now()
    var vr = RNG(s: 7)
    let vl = inf.valLoss(weights: w, data: corpusData, range: valRange, windows: 16, rng: &vr)
    print(String(format: "--- sample [%@] export %.3fs, %d chars in %.3fs (%.1f ms/char), val loss %.3f ---", tag, t1 - t0, cfg.sampleLen, t2 - t1, (t2 - t1) * 1000 / Double(cfg.sampleLen), vl))
    print("DESCRIPTION\n     The " + s)
    print("--- end sample ---")
}

// compile warmup: run first step & time it
let tStart = now()
var milestones: [Double] = [10, 30, 60, 120, 240]
var recent: [Float] = []
var lastLogT = tStart, lastLogStep = 0
var step = 0
var nanSeen = false
print(String(format: "graph build %.2fs", tStart - tBuild0))

doSample(tag: "step 0 (init)")
let tTrain0 = now()
var stepsAtStart = 0
while step < cfg.steps {
    let el = now() - tTrain0
    if cfg.seconds > 0 && el >= cfg.seconds { break }
    let (x, y) = batch()
    let frac = cfg.seconds > 0 ? el / cfg.seconds : Double(step) / Double(cfg.steps)
    let lr = lrAt(step: step, frac: frac)
    let t = Float(step + 1)
    let corr = Float((1 - pow(0.95, Double(t))).squareRoot() / (1 - pow(0.9, Double(t))))
    let l = tr.step(tokens: x, targets: y, lr: lr * corr, wd: lr * cfg.wd)
    if l.isNaN || l.isInfinite { print("NaN/Inf loss at step \(step)"); nanSeen = true; break }
    step += 1
    if step == 1 { print(String(format: "first step (includes MPSGraph compile): %.2fs, loss %.4f (ln256=5.545)", now() - tTrain0 - el, l)) }
    recent.append(l); if recent.count > 20 { recent.removeFirst() }
    let el2 = now() - tTrain0
    if let m = milestones.first, el2 >= m {
        milestones.removeFirst()
        print(String(format: "MILESTONE t=%.0fs step=%d loss(avg last %d)=%.4f", m, step, recent.count, recent.reduce(0, +) / Float(recent.count)))
    }
    if step % cfg.logEvery == 0 {
        let tn = now()
        let sps = Double(step - lastLogStep) / (tn - lastLogT)
        print(String(format: "step %6d  t=%6.1fs  loss %.4f  lr %.2e  %.2f steps/s  %.0f tok/s  RSS %.0f MB",
                     step, el2, l, lr, sps, sps * Double(cfg.batch * cfg.ctx), rssMB()))
        lastLogT = tn; lastLogStep = step
    }
    if cfg.sampleEvery > 0 && step % cfg.sampleEvery == 0 { doSample(tag: "step \(step), t=\(String(format: "%.0f", el2))s") }
}
let total = now() - tTrain0
print(String(format: "DONE steps=%d time=%.1fs avg %.2f steps/s %.0f tok/s", step, total, Double(step) / total, Double(step * cfg.batch * cfg.ctx) / total))
if !nanSeen { doSample(tag: "final") }
print(String(format: "RSS at end: %.0f MB (start %.0f MB)", rssMB(), rss0))

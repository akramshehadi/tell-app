import Foundation
import AVFoundation
import CoreGraphics
import CoreText
import CoreVideo

let W = 600
let H = 1300

func fail(_ m: String) -> Never {
    FileHandle.standardError.write(Data((m + "\n").utf8))
    exit(1)
}

struct Params {
    var kv: [String: String] = [:]
    func d(_ k: String, _ def: Double) -> Double {
        guard let v = kv[k] else { return def }
        guard let x = Double(v) else { fail("bad number for \(k): \(v)") }
        return x
    }
    func s(_ k: String, _ def: String) -> String { kv[k] ?? def }
}

func springProgress(_ t: Double, response: Double, zeta: Double) -> Double {
    if t <= 0 { return 0 }
    let w0 = 2 * Double.pi / response
    if abs(zeta - 1) < 1e-6 {
        return 1 - exp(-w0 * t) * (1 + w0 * t)
    }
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

func makeTiming(_ p: Params) -> (Double) -> Double {
    switch p.s("curve", "linear") {
    case "spring":
        let r = p.d("response", 0.5), z = p.d("damping", 0.8)
        return { t in springProgress(t, response: r, zeta: z) }
    case "bezier":
        let dur = p.d("dur", 0.35)
        let x1 = p.d("x1", 0.25), y1 = p.d("y1", 0.1), x2 = p.d("x2", 0.25), y2 = p.d("y2", 1.0)
        return { t in t <= 0 ? 0 : (t >= dur ? 1 : cubicBezierY(t / dur, x1, y1, x2, y2)) }
    case "linear":
        let dur = p.d("dur", 0.3)
        return { t in t <= 0 ? 0 : (t >= dur ? 1 : t / dur) }
    case let c:
        fail("unknown curve \(c)")
    }
}

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: srgb, components: [CGFloat(r), CGFloat(g), CGFloat(b), CGFloat(a)])!
}

func drawText(_ ctx: CGContext, _ s: String, x: Double, y: Double, size: Double, bold: Bool, color c: CGColor, right: Bool = false) {
    let font = CTFontCreateWithName((bold ? "Helvetica-Bold" : "Helvetica") as CFString, CGFloat(size), nil)
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): c,
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    let w = CTLineGetTypographicBounds(line, nil, nil, nil)
    ctx.textPosition = CGPoint(x: right ? x - w : x, y: y)
    CTLineDraw(line, ctx)
}

func makeContext(_ data: UnsafeMutableRawPointer?, bytesPerRow: Int) -> CGContext {
    CGContext(data: data, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: srgb,
              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
}

func flip(_ ctx: CGContext) {
    ctx.translateBy(x: 0, y: CGFloat(H))
    ctx.scaleBy(x: 1, y: -1)
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
}

func renderBackground() -> CGImage {
    let ctx = makeContext(nil, bytesPerRow: 0)
    flip(ctx)
    let grad = CGGradient(colorsSpace: srgb, colors: [color(0.10, 0.17, 0.40), color(0.36, 0.14, 0.42)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: CGFloat(H)), options: [])
    drawText(ctx, "Settings", x: 36, y: 110, size: 46, bold: true, color: color(1, 1, 1, 0.95))
    let labels = ["Wi-Fi", "Bluetooth", "Cellular", "Notifications", "Sounds", "Focus", "Screen Time", "General"]
    let values = ["Home", "On", "Off", "", "", "Work", "2h 14m", ""]
    for (i, l) in labels.enumerated() {
        let top = 160.0 + 110.0 * Double(i)
        drawText(ctx, l, x: 36, y: top + 66, size: 30, bold: false, color: color(1, 1, 1, 0.9))
        drawText(ctx, values[i] + "  >", x: 564, y: top + 66, size: 24, bold: false, color: color(1, 1, 1, 0.5), right: true)
        ctx.setFillColor(color(1, 1, 1, 0.25))
        ctx.fill(CGRect(x: 36, y: top + 109, width: 528, height: 1))
    }
    return ctx.makeImage()!
}

func roundedRect(_ ctx: CGContext, _ r: CGRect, _ radius: Double, _ c: CGColor) {
    ctx.setFillColor(c)
    ctx.addPath(CGPath(roundedRect: r, cornerWidth: CGFloat(radius), cornerHeight: CGFloat(radius), transform: nil))
    ctx.fillPath()
}

func drawElement(_ ctx: CGContext, kind: String, p: Double, scrim: Double) {
    switch kind {
    case "slide":
        let top = 1300.0 - 900.0 * p
        if scrim > 0 {
            ctx.setFillColor(color(0, 0, 0, scrim * min(max(p, 0), 1)))
            ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        }
        roundedRect(ctx, CGRect(x: 0, y: top, width: 600, height: 1300 + 200 - top), 40, color(1, 1, 1))
        roundedRect(ctx, CGRect(x: 270, y: top + 14, width: 60, height: 8), 4, color(0.78, 0.78, 0.8))
        drawText(ctx, "Share Sheet", x: 40, y: top + 90, size: 34, bold: true, color: color(0.1, 0.1, 0.12))
        drawText(ctx, "Choose how you want to send this.", x: 40, y: top + 132, size: 24, bold: false, color: color(0.45, 0.45, 0.5))
    case "scale":
        let size = 360.0 * (0.6 + 0.4 * p)
        roundedRect(ctx, CGRect(x: 300 - size / 2, y: 650 - size / 2, width: size, height: size), 56 * size / 360, color(1.0, 0.55, 0.1))
    case "fade":
        let a = min(max(p, 0), 1)
        roundedRect(ctx, CGRect(x: 120, y: 470, width: 360, height: 360), 40, lightPanel ? color(1, 1, 1, a) : color(0.05, 0.05, 0.08, a))
    default:
        fail("unknown kind \(kind)")
    }
}

let args = CommandLine.arguments
if args.count < 3 { fail("usage: gen <out.mov> <kind> [key=value ...]") }
let outPath = args[1]
let kind = args[2]
var params = Params()
for a in args.dropFirst(3) {
    guard let eq = a.firstIndex(of: "=") else { fail("expected key=value, got \(a)") }
    params.kv[String(a[..<eq])] = String(a[a.index(after: eq)...])
}
let fps = Int(params.d("fps", 60))
let start = params.d("start", 0.5)
let duration = params.d("duration", 2.5)
let bitrate = Int(params.d("bitrate", 4_000_000))
let scrim = params.d("scrim", 0)
let lightPanel = params.s("panel", "dark") == "light"
let drop = params.d("drop", 0)
let timing = makeTiming(params)
let frameCount = Int((duration * Double(fps)).rounded())

let url = URL(fileURLWithPath: outPath)
try? FileManager.default.removeItem(at: url)
let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: W,
    AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: bitrate,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
        AVVideoAllowFrameReorderingKey: false,
        AVVideoMaxKeyFrameIntervalKey: fps,
        AVVideoExpectedSourceFrameRateKey: fps,
    ] as [String: Any],
])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: W,
    kCVPixelBufferHeightKey as String: H,
])
writer.add(input)
guard writer.startWriting() else { fail("startWriting failed: \(String(describing: writer.error))") }
writer.startSession(atSourceTime: .zero)

let background = renderBackground()

for i in 0..<frameCount {
    if i > 0 && i < frameCount - 1 && Double(((i &* 2654435761) >> 7) % 1000) < drop * 1000 { continue }
    while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
    guard let pool = adaptor.pixelBufferPool else { fail("no pixel buffer pool") }
    var pbOpt: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pbOpt)
    guard let pb = pbOpt else { fail("pixel buffer alloc failed") }
    CVPixelBufferLockBaseAddress(pb, [])
    let ctx = makeContext(CVPixelBufferGetBaseAddress(pb), bytesPerRow: CVPixelBufferGetBytesPerRow(pb))
    ctx.draw(background, in: CGRect(x: 0, y: 0, width: W, height: H))
    flip(ctx)
    let t = Double(i) / Double(fps) - start
    drawElement(ctx, kind: kind, p: timing(t), scrim: scrim)
    CVPixelBufferUnlockBaseAddress(pb, [])
    if !adaptor.append(pb, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(fps))) {
        fail("append failed at frame \(i): \(String(describing: writer.error))")
    }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0)
writer.finishWriting { sem.signal() }
sem.wait()
if writer.status != .completed { fail("write failed: \(String(describing: writer.error))") }

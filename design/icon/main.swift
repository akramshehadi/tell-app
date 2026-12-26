import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

// MARK: - Palette

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [
        CGFloat((hex >> 16) & 255) / 255, CGFloat((hex >> 8) & 255) / 255, CGFloat(hex & 255) / 255, a,
    ])!
}
let paper = rgb(0xFBFAF7)
let ink = rgb(0x111111)
let vermilion = rgb(0xE03A1E)

// MARK: - Geometry

let canvas: CGFloat = 1024
let body: CGFloat = 824
let bodyOrigin: CGFloat = (canvas - body) / 2   // 100
let bodyRect = CGRect(x: bodyOrigin, y: bodyOrigin, width: body, height: body)

/// Continuous-corner rounded square (figma-style smoothing 0.6, radius 185).
func squirclePath() -> CGPath {
    let W = body
    let r: CGFloat = 185
    let s: CGFloat = 0.6
    let p = min((1 + s) * r, W / 2)
    let arcMeasure = 90 * (1 - s) * .pi / 180
    let arcLen = sin(arcMeasure / 2) * r * 2.0.squareRoot()
    let alpha = (.pi / 2 - arcMeasure) / 2
    let p3p4 = r * tan(alpha / 2)
    let beta = (.pi / 4) * s
    let c = p3p4 * cos(beta)
    let d = c * tan(beta)
    let b = (p - arcLen - c - d) / 3
    let a = 2 * b

    // Top-right corner in y-down local coordinates, from (W-p, 0) to (W, p).
    let start = CGPoint(x: W - p, y: 0)
    var cur = start
    var segs: [(CGPoint, CGPoint, CGPoint)] = []
    func rel(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: cur.x + dx, y: cur.y + dy) }
    do {
        let c1 = rel(a, 0), c2 = rel(a + b, 0), e = rel(a + b + c, d)
        segs.append((c1, c2, e)); cur = e
    }
    do {
        let k = 4.0 / 3.0 * tan(arcMeasure / 4) * r
        let e = rel(arcLen, arcLen)
        let c1 = rel(k * cos(alpha), k * sin(alpha))
        let c2 = CGPoint(x: e.x - k * cos(.pi / 2 - alpha), y: e.y - k * sin(.pi / 2 - alpha))
        segs.append((c1, c2, e)); cur = e
    }
    do {
        let c1 = rel(d, c), c2 = rel(d, b + c), e = rel(d, a + b + c)
        segs.append((c1, c2, e)); cur = e
    }

    // 90 degree clockwise rotation about the centre (y-down): (x, y) -> (W - y, x)
    let rot = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: W, ty: 0)
    let path = CGMutablePath()
    var t = CGAffineTransform.identity
    for k in 0..<4 {
        let s0 = start.applying(t)
        if k == 0 { path.move(to: s0) } else { path.addLine(to: s0) }
        for (c1, c2, e) in segs {
            path.addCurve(to: e.applying(t), control1: c1.applying(t), control2: c2.applying(t))
        }
        t = t.concatenating(rot)
    }
    path.closeSubpath()
    // y-down local -> canvas y-up
    var place = CGAffineTransform(translationX: bodyOrigin, y: bodyOrigin + W).scaledBy(x: 1, y: -1)
    return path.copy(using: &place)!
}

// MARK: - Text as paths

func fontBold(_ size: CGFloat) -> CTFont { CTFontCreateWithName("HelveticaNeue-Bold" as CFString, size, nil) }

func glyphPath(_ text: String, size: CGFloat, tracking: CGFloat = 0) -> CGPath {
    let font = fontBold(size)
    let attr = NSAttributedString(string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
    let line = CTLineCreateWithAttributedString(attr)
    let out = CGMutablePath()
    var idx = 0
    for run in (CTLineGetGlyphRuns(line) as! [CTRun]) {
        let n = CTRunGetGlyphCount(run)
        var glyphs = [CGGlyph](repeating: 0, count: n)
        var pos = [CGPoint](repeating: .zero, count: n)
        CTRunGetGlyphs(run, CFRange(location: 0, length: n), &glyphs)
        CTRunGetPositions(run, CFRange(location: 0, length: n), &pos)
        for i in 0..<n {
            if let g = CTFontCreatePathForGlyph(font, glyphs[i], nil) {
                var tr = CGAffineTransform(translationX: pos[i].x + CGFloat(idx) * tracking, y: pos[i].y)
                if let moved = g.copy(using: &tr) { out.addPath(moved) }
            }
            idx += 1
        }
    }
    return out
}

/// Scales `path` uniformly so its ink bounding box is `height` tall, then moves its
/// box so that (anchorX, anchorY) is at the given fractions of the box (0 = left/bottom).
func fit(_ path: CGPath, height: CGFloat, at p: CGPoint, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5)) -> CGPath {
    let bb = path.boundingBoxOfPath
    let k = height / bb.height
    var t = CGAffineTransform(translationX: -bb.minX, y: -bb.minY).concatenating(CGAffineTransform(scaleX: k, y: k))
    t = t.concatenating(CGAffineTransform(translationX: p.x - anchor.x * bb.width * k, y: p.y - anchor.y * bb.height * k))
    return path.copy(using: &t)!
}

// MARK: - Candidate drawing

struct Candidate {
    let name: String
    let ground: CGColor
    let topLift: CGFloat      // white overlay alpha at top
    let bottomShade: CGFloat  // black overlay alpha at bottom
    let edge: CGColor
    let draw: (CGContext) -> Void
}

func fillSquare(_ ctx: CGContext, _ rect: CGRect, _ color: CGColor, alpha: CGFloat = 1) {
    ctx.setFillColor(color.copy(alpha: alpha)!)
    ctx.fill(rect)
}

// 1. plate: two rows of exposures, one vermilion bracket at the largest gap.
func drawPlate(_ ctx: CGContext) {
    let n = 6
    let sq: CGFloat = 88
    let left: CGFloat = 184, travel: CGFloat = 840 - 184 - sq
    let upperY: CGFloat = 512 + 140, lowerY: CGFloat = 512 - 140
    let opac: [CGFloat] = [0.20, 0.30, 0.44, 0.60, 0.80, 1.0]
    func easeA(_ t: CGFloat) -> CGFloat { t }
    func easeB(_ t: CGFloat) -> CGFloat { 1 - pow(1 - t, 1.9) }
    var best = 0, bestGap: CGFloat = 0
    for i in 0..<n {
        let t = CGFloat(i) / CGFloat(n - 1)
        let xa = left + travel * easeA(t), xb = left + travel * easeB(t)
        fillSquare(ctx, CGRect(x: xa, y: upperY - sq / 2, width: sq, height: sq), ink, alpha: opac[i])
        fillSquare(ctx, CGRect(x: xb, y: lowerY - sq / 2, width: sq, height: sq), ink, alpha: opac[i])
        if abs(xb - xa) > bestGap { bestGap = abs(xb - xa); best = i }
    }
    let t = CGFloat(best) / CGFloat(n - 1)
    let xa = left + travel * easeA(t) + sq / 2, xb = left + travel * easeB(t) + sq / 2
    let w: CGFloat = 36
    let top = upperY - sq / 2 - 14, bot = lowerY + sq / 2 + 14, mid = 512 as CGFloat
    ctx.setStrokeColor(vermilion)
    ctx.setLineWidth(w)
    ctx.setLineJoin(.miter)
    ctx.setLineCap(.butt)
    let bp = CGMutablePath()
    bp.move(to: CGPoint(x: xa, y: top))
    bp.addLine(to: CGPoint(x: xa, y: mid))
    bp.addLine(to: CGPoint(x: xb, y: mid))
    bp.addLine(to: CGPoint(x: xb, y: bot))
    ctx.addPath(bp)
    ctx.strokePath()
}

// 2. x: giant vermilion X, small ink A B above.
func drawX(_ ctx: CGContext) {
    let xp = fit(glyphPath("X", size: 1000), height: 520, at: CGPoint(x: 512, y: 182), anchor: CGPoint(x: 0.5, y: 0))
    let xb = xp.boundingBoxOfPath
    let ab = fit(glyphPath("A  B", size: 1000, tracking: 40), height: 90, at: CGPoint(x: xb.minX, y: 738), anchor: CGPoint(x: 0, y: 0))
    ctx.setFillColor(ink); ctx.addPath(ab); ctx.fillPath()
    ctx.setFillColor(vermilion); ctx.addPath(xp); ctx.fillPath()
}

// 3. stop: paper T, vermilion full stop on ink.
struct Ghost { let dx: CGFloat; let alpha: CGFloat }   // dx: distance left of the final T

/// The T + full stop group. `ghosts` are earlier exposures of the T, listed furthest first.
/// `outline` draws ghosts as strokes (width `strokeW`) knocked out where nearer exposures cover them.
func drawStopGroup(_ ctx: CGContext, capH: CGFloat, fg: CGColor, ghosts: [Ghost] = [], outline: Bool = false,
                   strokeW: CGFloat = 0, nudge: CGPoint = CGPoint(x: -6, y: -4),
                   runs: [Ghost] = [], rule: CGFloat = 0) {
    let T = glyphPath("T", size: 1000)
    let tb = T.boundingBoxOfPath
    // stem edges: x extent of points on the baseline
    var stemMin = CGFloat.infinity, stemMax = -CGFloat.infinity
    T.applyWithBlock { e in
        let el = e.pointee
        let n = el.type == .addCurveToPoint ? 3 : (el.type == .addQuadCurveToPoint ? 2 : (el.type == .closeSubpath ? 0 : 1))
        for i in 0..<n {
            let q = el.points[i]
            if abs(q.y - tb.minY) < 0.5 { stemMin = min(stemMin, q.x); stemMax = max(stemMax, q.x) }
        }
    }
    let k = capH / tb.height
    let stemW = (stemMax - stemMin) * k
    // full stop: a square the width of the stem, tucked under the right arm
    let dot = stemW * 1.0
    let gap = stemW * 0.34
    let tW = tb.width * k
    let stemRight = (stemMax - tb.minX) * k
    let dotLeft = stemRight + gap
    let totalW = max(tW, dotLeft + dot)
    let spread = ghosts.map { $0.dx }.max() ?? 0
    let ox = 512 - (totalW + spread) / 2 + spread + nudge.x, oy = 512 - capH / 2 + nudge.y
    func placed(_ dx: CGFloat) -> CGPath {
        var tr = CGAffineTransform(translationX: -tb.minX, y: -tb.minY).concatenating(CGAffineTransform(scaleX: k, y: k))
            .concatenating(CGAffineTransform(translationX: ox - dx, y: oy))
        return T.copy(using: &tr)!
    }
    let final = placed(0)
    if outline {
        // stroke sits inside each ghost's silhouette, so ghosts are exactly the size of the final T
        ctx.setLineWidth(strokeW * 2); ctx.setLineJoin(.miter)
        for (i, g) in ghosts.enumerated() {
            ctx.saveGState()
            // knock out the exposures nearer than this one so lines do not tangle
            ctx.addRect(CGRect(x: 0, y: 0, width: canvas, height: canvas))
            for h in ghosts[(i + 1)...] { ctx.addPath(placed(h.dx)) }
            ctx.addPath(final)
            ctx.clip(using: .evenOdd)
            ctx.addPath(placed(g.dx)); ctx.clip()
            ctx.setStrokeColor(fg.copy(alpha: g.alpha)!)
            ctx.addPath(placed(g.dx)); ctx.strokePath()
            ctx.restoreGState()
        }
    } else {
        for g in ghosts {
            ctx.setFillColor(fg.copy(alpha: g.alpha)!); ctx.addPath(placed(g.dx)); ctx.fillPath()
        }
    }
    // earlier exposures of the full stop (dx in square widths left of the final square), behind the T
    let finalX = ox + dotLeft
    if rule > 0, let far = runs.map({ $0.dx }).max() {
        let x0 = finalX - far * dot
        ctx.setFillColor(paper.copy(alpha: 0.35)!)
        ctx.fill(CGRect(x: x0, y: oy - rule, width: finalX + dot - x0, height: rule))
    }
    for g in runs {
        fillSquare(ctx, CGRect(x: finalX - g.dx * dot, y: oy, width: dot, height: dot), vermilion, alpha: g.alpha)
    }
    ctx.setFillColor(fg); ctx.addPath(final); ctx.fillPath()
    ctx.setFillColor(vermilion)
    ctx.fill(CGRect(x: finalX, y: oy, width: dot, height: dot))
}

func drawStop(_ ctx: CGContext) { drawStopGroup(ctx, capH: 600, fg: paper) }

let trailGhosts: [Ghost] = [Ghost(dx: 250, alpha: 0.12), Ghost(dx: 150, alpha: 0.22), Ghost(dx: 74, alpha: 0.38)]
func drawStopTrail(_ ctx: CGContext) { drawStopGroup(ctx, capH: 420, fg: paper, ghosts: trailGhosts) }
func drawStopTrailPaper(_ ctx: CGContext) { drawStopGroup(ctx, capH: 420, fg: ink, ghosts: trailGhosts) }
func drawStopOutline(_ ctx: CGContext) {
    drawStopGroup(ctx, capH: 420, fg: paper, ghosts: [Ghost(dx: 250, alpha: 0.35), Ghost(dx: 150, alpha: 0.55), Ghost(dx: 74, alpha: 0.85)],
                  outline: true, strokeW: canvas * 0.015)
}

// 8-10. the full stop is the thing that moved: earlier exposures of the square, behind the T.
// Ghost dx is in square widths left of the final square, centre to centre.
let runGhosts: [Ghost] = [Ghost(dx: 3.1, alpha: 0.18), Ghost(dx: 1.9, alpha: 0.32), Ghost(dx: 0.9, alpha: 0.55)]
let run2Ghosts: [Ghost] = [Ghost(dx: 3.55, alpha: 0.22), Ghost(dx: 2.45, alpha: 0.45)]
func drawStopRun(_ ctx: CGContext) { drawStopGroup(ctx, capH: 600, fg: paper, runs: runGhosts) }
func drawStopRun2(_ ctx: CGContext) { drawStopGroup(ctx, capH: 600, fg: paper, runs: run2Ghosts) }
func drawStopRunLine(_ ctx: CGContext) { drawStopGroup(ctx, capH: 600, fg: paper, runs: run2Ghosts, rule: canvas * 0.006) }

// 4. trail: the unknown X as a multiple exposure, building from faint to solid.
func drawTrail(_ ctx: CGContext) {
    let xp = fit(glyphPath("X", size: 1000), height: 500, at: CGPoint(x: 0, y: 262), anchor: CGPoint(x: 0, y: 0))
    let w = xp.boundingBoxOfPath.width
    let travel: CGFloat = 170
    let total = w + travel
    let x0 = 512 - total / 2
    let opac: [CGFloat] = [0.14, 0.22, 0.34, 0.52, 0.74, 1.0]
    func ease(_ t: CGFloat) -> CGFloat { t * t * (3 - 2 * t) }
    for i in 0..<6 {
        let dx = x0 + travel * ease(CGFloat(i) / 5)
        var tr = CGAffineTransform(translationX: dx, y: 0)
        ctx.setFillColor(vermilion.copy(alpha: opac[i])!)
        ctx.addPath(xp.copy(using: &tr)!); ctx.fillPath()
    }
}

let candidates: [Candidate] = [
    Candidate(name: "plate", ground: paper, topLift: 0.55, bottomShade: 0.035, edge: rgb(0x000000, 0.10), draw: drawPlate),
    Candidate(name: "x", ground: paper, topLift: 0.55, bottomShade: 0.035, edge: rgb(0x000000, 0.10), draw: drawX),
    Candidate(name: "stop", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStop),
    Candidate(name: "trail", ground: paper, topLift: 0.55, bottomShade: 0.035, edge: rgb(0x000000, 0.10), draw: drawTrail),
    Candidate(name: "stop-trail", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStopTrail),
    Candidate(name: "stop-trail-paper", ground: paper, topLift: 0.55, bottomShade: 0.035, edge: rgb(0x000000, 0.10), draw: drawStopTrailPaper),
    Candidate(name: "stop-outline", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStopOutline),
    Candidate(name: "stop-run", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStopRun),
    Candidate(name: "stop-run-2", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStopRun2),
    Candidate(name: "stop-run-line", ground: ink, topLift: 0.07, bottomShade: 0.0, edge: rgb(0xFFFFFF, 0.14), draw: drawStopRunLine),
]

// MARK: - Rendering

func makeContext(_ w: Int, _ h: Int) -> CGContext {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high
    c.setAllowsAntialiasing(true)
    c.setShouldAntialias(true)
    return c
}

func render(_ cand: Candidate) -> CGImage {
    let ctx = makeContext(Int(canvas), Int(canvas))
    let shape = squirclePath()
    // ground with drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: rgb(0x000000, 0.30))
    ctx.setFillColor(cand.ground)
    ctx.addPath(shape); ctx.fillPath()
    ctx.restoreGState()
    // artwork clipped to the shape
    ctx.saveGState()
    ctx.addPath(shape); ctx.clip()
    // faint top-to-bottom tone shift
    let colors = [rgb(0xFFFFFF, cand.topLift), rgb(0xFFFFFF, 0), rgb(0x000000, 0), rgb(0x000000, cand.bottomShade)] as CFArray
    let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 0.5, 0.5, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: bodyRect.maxY), end: CGPoint(x: 0, y: bodyRect.minY), options: [])
    cand.draw(ctx)
    // 1 px inner edge
    ctx.addPath(shape)
    ctx.setStrokeColor(cand.edge)
    ctx.setLineWidth(2)
    ctx.strokePath()
    ctx.restoreGState()
    return ctx.makeImage()!
}

func writePNG(_ img: CGImage, _ path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write failed: \(path)") }
}

/// Halving downscale for clean small sizes.
func scaled(_ img: CGImage, to size: Int) -> CGImage {
    var cur = img
    while cur.width > size {
        let next = max(size, cur.width / 2)
        let c = makeContext(next, next)
        c.draw(cur, in: CGRect(x: 0, y: 0, width: next, height: next))
        cur = c.makeImage()!
    }
    return cur
}

func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, y: CGFloat, size: CGFloat, color: CGColor, weight: String = "HelveticaNeue-Medium") {
    let font = CTFontCreateWithName(weight as CFString, size, nil)
    let attr = NSAttributedString(string: s, attributes: [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
    ])
    let line = CTLineCreateWithAttributedString(attr)
    ctx.textPosition = CGPoint(x: x, y: y)
    CTLineDraw(line, ctx)
}

let sizes = [256, 128, 64, 32]

func sheet(_ images: [(String, CGImage)], labels: [String]) -> CGImage {
    let pad: CGFloat = 60, groupGap: CGFloat = 64, iconGap: CGFloat = 28
    let groupW: CGFloat = CGFloat(sizes.reduce(0, +)) + iconGap * CGFloat(sizes.count - 1)
    let W = Int(pad * 2 + groupW * CGFloat(images.count) + groupGap * CGFloat(images.count - 1))
    let stripH: CGFloat = 390
    let H = Int(stripH * 2)
    let ctx = makeContext(W, H)
    let strips: [(CGColor, CGColor, CGColor, CGFloat)] = [
        (rgb(0xE8E8E8), rgb(0x111111), rgb(0x555555), stripH),   // light strip on top
        (rgb(0x2A2A2A), rgb(0xF2F2F2), rgb(0x9A9A9A), 0),        // dark strip below
    ]
    for (bg, fg, dim, y0) in strips {
        ctx.setFillColor(bg)
        ctx.fill(CGRect(x: 0, y: y0, width: CGFloat(W), height: stripH))
        for (gi, (_, img)) in images.enumerated() {
            var x = pad + CGFloat(gi) * (groupW + groupGap)
            drawText(ctx, labels[gi], x: x, y: y0 + stripH - 56, size: 26, color: fg, weight: "HelveticaNeue-Bold")
            let baseY = y0 + 70
            for s in sizes {
                let small = s == 1024 ? img : scaled(img, to: s)
                ctx.draw(small, in: CGRect(x: x, y: baseY + (256 - CGFloat(s)) / 2, width: CGFloat(s), height: CGFloat(s)))
                drawText(ctx, "\(s)", x: x, y: y0 + 34, size: 15, color: dim)
                x += CGFloat(s) + iconGap
            }
        }
    }
    return ctx.makeImage()!
}

// MARK: - Main

let outDir = "out"
var rendered: [(String, CGImage)] = []
for c in candidates {
    let img = render(c)
    writePNG(img, "\(outDir)/\(c.name)-1024.png")
    rendered.append((c.name, img))
}
func byName(_ names: [String]) -> [(String, CGImage)] { names.map { n in rendered.first { $0.0 == n }! } }
let round1 = ["plate", "x", "stop", "trail"]
writePNG(sheet(byName(round1), labels: round1.enumerated().map { "\($0.offset + 1)  \($0.element)" }), "\(outDir)/sheet.png")
let round2 = ["stop", "trail", "stop-trail", "stop-trail-paper", "stop-outline"]
let round2Labels = ["3  stop", "4  trail", "5  stop-trail", "6  stop-trail-paper", "7  stop-outline"]
writePNG(sheet(byName(round2), labels: round2Labels), "\(outDir)/sheet2.png")
let round3 = ["stop", "stop-run", "stop-run-2", "stop-run-line"]
writePNG(sheet(byName(round3), labels: ["3  stop", "8  stop-run", "9  stop-run-2", "10  stop-run-line"]), "\(outDir)/sheet3.png")
// Debug aid: 64 and 32 px renders enlarged, nearest neighbour, to judge small sizes.
if CommandLine.arguments.contains("--zoom") {
    let z = makeContext(4 * 256 + 5 * 20, 2 * 256 + 3 * 20)
    z.interpolationQuality = .none
    z.setFillColor(rgb(0xE8E8E8)); z.fill(CGRect(x: 0, y: 0, width: 2000, height: 600))
    for (i, (_, img)) in rendered.enumerated() {
        let x = CGFloat(20 + i * 276)
        z.draw(scaled(img, to: 64), in: CGRect(x: x, y: 296, width: 256, height: 256))
        z.draw(scaled(img, to: 32), in: CGRect(x: x, y: 20, width: 256, height: 256))
    }
    writePNG(z.makeImage()!, "out/_zoom.png")
}
print("ok")

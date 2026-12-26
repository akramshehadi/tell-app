import AppKit
import QuartzCore

final class SquareLayer: CALayer {
    override func action(forKey event: String) -> CAAction? { NSNull() }
}

struct OverlayInfo {
    let a: Curve
    let b: Curve
    let specA: String
    let specB: String
    let headline: String
    let gap: GapAnalysis
}

struct PlayResult {
    let curve: Curve
    let log: FrameLog
    let refreshInterval: Double
}

final class StageView: NSView {
    static let trackX0: CGFloat = 60
    static let trackX1: CGFloat = 840
    static let squareSize: CGFloat = 48
    static let background = NSColor(white: 0.105, alpha: 1)

    var overlay: OverlayInfo? {
        didSet {
            square.isHidden = overlay != nil
            needsDisplay = true
        }
    }
    private(set) var isPlaying = false

    private let square = SquareLayer()
    private var link: CADisplayLink?
    private var curve: Curve = .linear(duration: 0.3)
    private var settle = 0.0
    private var startTarget: Double?
    private var log = FrameLog()
    private var linkDurations: [Double] = []
    private var completion: ((PlayResult) -> Void)?
    private var currentProgress = 0.0

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        square.bounds = CGRect(x: 0, y: 0, width: StageView.squareSize, height: StageView.squareSize)
        square.cornerRadius = 11
        square.backgroundColor = NSColor(calibratedRed: 0.93, green: 0.94, blue: 0.97, alpha: 1).cgColor
        layer?.addSublayer(square)
        applyProgress(0)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }
    override func layout() {
        super.layout()
        applyProgress(currentProgress)
    }

    @discardableResult
    private func applyProgress(_ p: Double) -> Double {
        currentProgress = p
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let x = StageView.trackX0 + CGFloat(p) * (StageView.trackX1 - StageView.trackX0)
        square.position = CGPoint(x: x, y: bounds.height / 2)
        CATransaction.commit()
        return Double((square.position.x - StageView.trackX0) / (StageView.trackX1 - StageView.trackX0))
    }

    func resetSquare() { applyProgress(0) }

    func play(_ curve: Curve, completion: @escaping (PlayResult) -> Void) {
        guard window != nil else { return }
        link?.invalidate()
        self.curve = curve
        settle = curve.settleTime
        startTarget = nil
        log = FrameLog()
        linkDurations = []
        self.completion = completion
        isPlaying = true
        applyProgress(0)
        let l = displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        guard isPlaying else { return }
        let target = l.targetTimestamp
        linkDurations.append(l.targetTimestamp - l.timestamp)
        let start = startTarget ?? target
        startTarget = start
        let t = target - start
        let drawn = applyProgress(curve.progress(at: t))
        log.frames.append(.init(target: target, progress: drawn))
        guard t >= settle else { return }
        link?.invalidate()
        link = nil
        isPlaying = false
        let result = PlayResult(curve: curve, log: log, refreshInterval: median(linkDurations))
        let done = completion
        completion = nil
        done?(result)
    }

    override func draw(_ dirtyRect: NSRect) {
        StageView.background.setFill()
        bounds.fill()
        if let o = overlay { drawOverlay(o) } else { drawTrack() }
    }

    private func drawTrack() {
        let y = bounds.height / 2
        NSColor(white: 1, alpha: 0.12).setStroke()
        let line = NSBezierPath()
        line.move(to: NSPoint(x: StageView.trackX0, y: y))
        line.line(to: NSPoint(x: StageView.trackX1, y: y))
        line.lineWidth = 1
        line.stroke()
        for x in [StageView.trackX0, StageView.trackX1] {
            let tick = NSBezierPath()
            tick.move(to: NSPoint(x: x, y: y - 36))
            tick.line(to: NSPoint(x: x, y: y + 36))
            tick.stroke()
        }
    }

    private static let colorA = NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.22, alpha: 1)
    private static let colorB = NSColor(calibratedRed: 0.30, green: 0.76, blue: 1.0, alpha: 1)

    private func label(_ s: String, at p: NSPoint, size: CGFloat = 11, color: NSColor = NSColor(white: 1, alpha: 0.7), rightAlign: Bool = false) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular),
            .foregroundColor: color,
        ]
        let str = s as NSString
        var origin = p
        if rightAlign { origin.x -= str.size(withAttributes: attrs).width }
        str.draw(at: origin, withAttributes: attrs)
    }

    private func drawOverlay(_ o: OverlayInfo) {
        let h = bounds.height
        func Y(_ top: CGFloat) -> CGFloat { h - top }
        let x0 = StageView.trackX0, x1 = StageView.trackX1
        let travel = x1 - x0
        let size: CGFloat = 22
        let rowA = Y(70), rowB = Y(128), track = Y(99)

        label(o.headline, at: NSPoint(x: 24, y: Y(26)), size: 15, color: .white)
        label("A  \(o.specA)", at: NSPoint(x: 24, y: Y(44)), size: 10, color: StageView.colorA)
        label("B  \(o.specB)", at: NSPoint(x: 460, y: Y(44)), size: 10, color: StageView.colorB)

        NSColor(white: 1, alpha: 0.12).setStroke()
        let line = NSBezierPath()
        line.move(to: NSPoint(x: x0, y: track))
        line.line(to: NSPoint(x: x1, y: track))
        line.stroke()

        func box(_ p: Double, row: CGFloat) -> NSRect {
            NSRect(x: x0 + CGFloat(p) * travel - size / 2, y: row - size / 2, width: size, height: size)
        }
        for t in o.gap.frameTimes {
            StageView.colorA.withAlphaComponent(0.2).setFill()
            NSBezierPath(roundedRect: box(o.a.progress(at: t), row: rowA), xRadius: 5, yRadius: 5).fill()
            StageView.colorB.withAlphaComponent(0.2).setFill()
            NSBezierPath(roundedRect: box(o.b.progress(at: t), row: rowB), xRadius: 5, yRadius: 5).fill()
        }
        let tMax = o.gap.maxGapTime
        for (c, row, col) in [(o.a, rowA, StageView.colorA), (o.b, rowB, StageView.colorB)] {
            col.setStroke()
            let p = NSBezierPath(roundedRect: box(c.progress(at: tMax), row: row), xRadius: 5, yRadius: 5)
            p.lineWidth = 1.5
            p.stroke()
        }
        let xa = x0 + CGFloat(o.a.progress(at: tMax)) * travel
        let xb = x0 + CGFloat(o.b.progress(at: tMax)) * travel
        NSColor.white.setStroke()
        let bridge = NSBezierPath()
        bridge.move(to: NSPoint(x: xa, y: rowA - size / 2))
        bridge.line(to: NSPoint(x: xa, y: rowB + size / 2))
        bridge.move(to: NSPoint(x: xb, y: rowA - size / 2))
        bridge.line(to: NSPoint(x: xb, y: rowB + size / 2))
        bridge.lineWidth = 0.75
        bridge.stroke()

        let plot = NSRect(x: x0, y: Y(284), width: travel, height: 112)
        NSColor(white: 1, alpha: 0.05).setFill()
        plot.fill()
        let dur = o.gap.duration
        var lo = 0.0, hi = 1.0
        var t = 0.0
        while t <= dur {
            for p in [o.a.progress(at: t), o.b.progress(at: t)] { lo = min(lo, p); hi = max(hi, p) }
            t += 0.002
        }
        let pad = (hi - lo) * 0.06
        lo -= pad; hi += pad
        func pt(_ t: Double, _ p: Double) -> NSPoint {
            NSPoint(x: plot.minX + CGFloat(t / dur) * plot.width, y: plot.minY + CGFloat((p - lo) / (hi - lo)) * plot.height)
        }
        NSColor(white: 1, alpha: 0.15).setStroke()
        let one = NSBezierPath()
        one.move(to: pt(0, 1)); one.line(to: pt(dur, 1))
        one.setLineDash([3, 3], count: 2, phase: 0)
        one.stroke()
        for (c, col) in [(o.a, StageView.colorA), (o.b, StageView.colorB)] {
            let path = NSBezierPath()
            var tt = 0.0
            path.move(to: pt(0, 0))
            while tt <= dur { path.line(to: pt(tt, c.progress(at: tt))); tt += 0.001 }
            col.setStroke()
            path.lineWidth = 1.5
            path.stroke()
            col.setFill()
            for ft in o.gap.frameTimes {
                let p = pt(ft, c.progress(at: ft))
                NSBezierPath(ovalIn: NSRect(x: p.x - 1.5, y: p.y - 1.5, width: 3, height: 3)).fill()
            }
        }
        let m = NSBezierPath()
        m.move(to: pt(tMax, lo)); m.line(to: pt(tMax, hi))
        m.setLineDash([4, 3], count: 2, phase: 0)
        NSColor.white.setStroke()
        m.lineWidth = 1
        m.stroke()
        let text = String(format: "largest gap %.1f pt at %.0f ms", o.gap.maxGapPoints, tMax * 1000)
        let mx = pt(tMax, hi).x
        // Low in the plot, right of the marker: the curves have already risen out of that corner.
        if mx > plot.maxX - 230 {
            label(text, at: NSPoint(x: mx - 6, y: plot.minY + 10), size: 11, color: .white, rightAlign: true)
        } else {
            label(text, at: NSPoint(x: mx + 6, y: plot.minY + 10), size: 11, color: .white)
        }
        label("0 ms", at: NSPoint(x: plot.minX, y: plot.minY - 14), size: 10)
        label(String(format: "%.0f ms", dur * 1000), at: NSPoint(x: plot.maxX, y: plot.minY - 14), size: 10, rightAlign: true)
        label("progress", at: NSPoint(x: 6, y: plot.maxY - 12), size: 10)
    }
}

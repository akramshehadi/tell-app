import AppKit
import SwiftUI
import Observation
import TellCore

enum PlayOutcome: Equatable {
    case finished(clean: Bool, frames: Int, worstGap: Double)
    /// Replaced by another play. `settled` says whether the motion had come to rest before it was cut.
    case cut(settled: Bool, clean: Bool)
    case cancelled
}

/// What the model talks to. The view does the drawing and registers itself here.
@MainActor @Observable
final class StageController {
    private(set) var isPlaying = false
    /// Measured from the display link when a play has run on this screen, else the screen's maximum rate.
    private(set) var refreshRate: Double?
    /// How far the moving edge of the stimulus travels, in points, for the current size and stimulus.
    private(set) var travelPoints = 0.0
    private(set) var backingScale = 2.0

    @ObservationIgnored private(set) var lastFrameLog: FrameLog?
    @ObservationIgnored fileprivate weak var view: StageNSView?

    @ObservationIgnored var stimulus: StimulusKind = .slide { didSet { view?.configurationChanged() } }
    @ObservationIgnored var objectColor: NSColor = .controlAccentColor { didSet { view?.configurationChanged() } }
    @ObservationIgnored var objectCornerRadius: CGFloat = 0 { didSet { view?.configurationChanged() } }
    @ObservationIgnored var objectSize: CGFloat = 96 { didSet { view?.configurationChanged() } }
    /// How far past its end the moving motion goes, as a multiple of the travel; the travel shrinks to keep that peak on the stage.
    @ObservationIgnored var reach = 1.0 { didSet { view?.configurationChanged() } }
    @ObservationIgnored var accessibilityState = "Idle"

    var hasWindow: Bool { view?.window != nil }

    /// Cancels a play in progress (its completion gets `.cancelled`) and starts this one from rest.
    /// Without a view in a window nothing can be shown, so the completion gets `.cancelled` at once.
    func play(_ spec: MotionSpec, completion: @escaping (PlayOutcome) -> Void) {
        guard let view else { return completion(.cancelled) }
        view.play(spec, completion: completion)
    }

    func cancel() { view?.cancelPlay() }

    /// Rests the object part-way along its travel, for snapshots of a play in flight.
    func rest(at progress: Double) { view?.rest(at: progress) }

    fileprivate func register(_ view: StageNSView) {
        self.view = view
        view.configurationChanged()
    }

    fileprivate func unregister(_ view: StageNSView) {
        if self.view === view { self.view = nil }
    }

    // The view publishes through these so every write to observed state is in one place.
    fileprivate func publish(isPlaying: Bool) { if self.isPlaying != isPlaying { self.isPlaying = isPlaying } }
    fileprivate func publish(refreshRate: Double?) { if self.refreshRate != refreshRate { self.refreshRate = refreshRate } }
    fileprivate func publish(travelPoints: Double) { if self.travelPoints != travelPoints { self.travelPoints = travelPoints } }
    fileprivate func publish(backingScale: Double) { if self.backingScale != backingScale { self.backingScale = backingScale } }
    fileprivate func publish(frameLog: FrameLog?) { lastFrameLog = frameLog }
}

/// Where the stimulus object sits and how far it travels inside a stage of a given size. The stage view
/// draws with it and the Bench uses it to size the pixel-resolution warning without a stage on screen.
enum StageGeometry {
    struct Layout { var objectSize: CGSize; var center: CGPoint; var travel: CGFloat }

    static func layout(stimulus: StimulusKind, size: CGSize, objectSize: CGFloat, reach: Double = 1) -> Layout {
        switch stimulus {
        case .slide:
            let slide = StageTravel.slide(width: size.width, objectSize: objectSize, reach: reach)
            return Layout(
                objectSize: CGSize(width: objectSize, height: objectSize),
                center: CGPoint(x: slide.start, y: size.height / 2), travel: slide.travel)
        case .sheet:
            let sheet = CGSize(width: size.width * 0.62, height: size.height * 0.78)
            return Layout(objectSize: sheet, center: CGPoint(x: size.width / 2, y: sheet.height / 2), travel: sheet.height)
        case .scale:
            let panel = CGSize(width: size.width * 0.42, height: size.height * 0.56)
            return Layout(
                objectSize: panel, center: CGPoint(x: size.width / 2, y: size.height / 2),
                travel: 0.2 * max(panel.width, panel.height))
        }
    }
}

final class StageNSView: NSView {
    private static let holdAfterSettling = 0.25
    private static let fade = 0.12

    private struct Play {
        let spec: MotionSpec
        let completion: (PlayOutcome) -> Void
        let motionEnd: Double
        var start: Double?
        var elapsed = 0.0
        var log = FrameLog(expectedInterval: .greatestFiniteMagnitude)
        var warmUp = WarmUp()
    }

    /// The first 100 to 300 ms after the stage joins a window, SwiftUI is still laying the new screen out on the
    /// main thread and a display that was idle is ramping up, so frames arrive late (measured: gaps of 15 to 70 ms
    /// that voided the first play). The object waits at rest, unlogged, until the stage has settled and the link
    /// delivers steady frames, so the late-frame rule only ever judges motion.
    private struct WarmUp {
        static let steadyFrames = 4
        static let giveUp = 0.5
        static let settleAfterAttach = 0.5
        var first: Double?
        var previous: Double?
        var steady = 0

        mutating func isWarm(timestamp: Double, interval: Double, settled: Bool) -> Bool {
            guard settled else { return false }
            guard let previous, let first else {
                first = timestamp
                previous = timestamp
                return false
            }
            steady = timestamp - previous <= 1.25 * interval ? steady + 1 : 0
            self.previous = timestamp
            return steady >= Self.steadyFrames || timestamp - first > Self.giveUp
        }
    }

    fileprivate weak var controller: StageController?
    private let objectLayer = CALayer()
    private var link: CADisplayLink?
    private var active: Play?
    private var progress = 0.0
    private var travel = 0.0
    private var measuredRate: Double?
    private var snapToken = 0
    private var settledAt = 0.0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = true
        objectLayer.cornerCurve = .continuous
        layer?.addSublayer(objectLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("StageNSView is created in code") }

    override var isFlipped: Bool { false }

    // MARK: Accessibility

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .image }
    override func accessibilityLabel() -> String? { "Stage" }
    override func accessibilityValue() -> Any? { controller?.accessibilityState ?? "Idle" }

    // MARK: Lifecycle

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeScreenNotification, object: window)
        if newWindow == nil { abort(with: .cancelled) }
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidChangeScreen), name: NSWindow.didChangeScreenNotification, object: window)
        measuredRate = nil
        settledAt = CACurrentMediaTime() + WarmUp.settleAfterAttach
        publishRate()
        viewDidChangeBackingProperties()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let scale = window?.backingScaleFactor ?? 2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.contentsScale = scale
        objectLayer.contentsScale = scale
        CATransaction.commit()
        controller?.publish(backingScale: scale)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        configurationChanged()
    }

    override func layout() {
        super.layout()
        configurationChanged()
    }

    @objc private func windowDidChangeScreen() {
        measuredRate = nil
        publishRate()
        guard let play = active else { return }
        abort(with: .finished(clean: false, frames: play.log.frameCount, worstGap: play.log.worstGap))
    }

    private func publishRate() {
        let screenRate = window?.screen?.maximumFramesPerSecond
        controller?.publish(refreshRate: measuredRate ?? screenRate.map(Double.init))
    }

    // MARK: Geometry

    /// Re-reads stimulus and appearance from the controller and lays the object out at its current progress.
    fileprivate func configurationChanged() {
        guard let controller else { return }
        let geometry = StageGeometry.layout(
            stimulus: controller.stimulus, size: bounds.size, objectSize: controller.objectSize, reach: controller.reach)
        let objectSize = geometry.objectSize
        let center = geometry.center
        travel = geometry.travel
        let color = controller.objectColor
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        objectLayer.bounds = CGRect(origin: .zero, size: objectSize)
        objectLayer.position = center
        objectLayer.cornerRadius = min(controller.objectCornerRadius, min(objectSize.width, objectSize.height) / 2)
        effectiveAppearance.performAsCurrentDrawingAppearance {
            objectLayer.backgroundColor = color.cgColor
        }
        apply(progress: progress)
        CATransaction.commit()
        controller.publish(travelPoints: Double(travel))
    }

    fileprivate func rest(at p: Double) { withoutActions { apply(progress: p) } }

    private func apply(progress p: Double) {
        progress = p
        switch controller?.stimulus ?? .slide {
        case .slide: objectLayer.transform = CATransform3DMakeTranslation(CGFloat(p) * travel, 0, 0)
        case .sheet: objectLayer.transform = CATransform3DMakeTranslation(0, -CGFloat(1 - p) * travel, 0)
        case .scale:
            let s = CGFloat(0.6 + 0.4 * p)
            objectLayer.transform = CATransform3DMakeScale(s, s, 1)
        }
    }

    private func withoutActions(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }

    // MARK: Playing

    fileprivate func play(_ spec: MotionSpec, completion: @escaping (PlayOutcome) -> Void) {
        if let running = active {
            let settled = running.elapsed >= running.spec.settlingDuration
            abort(with: .cut(settled: settled, clean: running.log.isClean), keepPlayingFlag: true)
        }
        guard window != nil else {
            controller?.publish(isPlaying: false)
            return completion(.cancelled)
        }
        snapToken &+= 1
        active = Play(spec: spec, completion: completion, motionEnd: spec.settlingDuration + Self.holdAfterSettling)
        controller?.publish(isPlaying: true)
        let link = displayLink(target: self, selector: #selector(tick(_:)))
        if let fps = window?.screen?.maximumFramesPerSecond {
            link.preferredFrameRateRange = CAFrameRateRange(
                minimum: Float(fps), maximum: Float(fps), preferred: Float(fps))
        }
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    fileprivate func cancelPlay() { abort(with: .cancelled) }

    @objc private func tick(_ link: CADisplayLink) {
        guard var play = active else { return link.invalidate() }
        let now = link.targetTimestamp
        if play.start == nil {
            let interval = now - link.timestamp
            if interval.isFinite, interval > 0, !play.warmUp.isWarm(timestamp: now, interval: interval, settled: now >= settledAt) {
                active = play
                return
            }
            play.start = now
            if interval.isFinite, interval > 0 {
                play.log = FrameLog(expectedInterval: interval)
                measuredRate = (10 / interval).rounded() / 10
                publishRate()
            }
        }
        let t = now - (play.start ?? now)
        play.elapsed = t
        let fadeOutEnd = play.motionEnd + Self.fade
        if t < play.motionEnd {
            play.log.record(timestamp: now)
            withoutActions {
                objectLayer.opacity = 1
                apply(progress: play.spec.progress(at: t))
            }
        } else if t < fadeOutEnd {
            withoutActions { objectLayer.opacity = Float(1 - (t - play.motionEnd) / Self.fade) }
        } else if t < fadeOutEnd + Self.fade {
            // Invisible here, so jumping back to rest is never seen as motion.
            withoutActions {
                apply(progress: 0)
                objectLayer.opacity = Float((t - fadeOutEnd) / Self.fade)
            }
        } else {
            withoutActions {
                apply(progress: 0)
                objectLayer.opacity = 1
            }
            active = nil
            link.invalidate()
            self.link = nil
            controller?.publish(frameLog: play.log)
            controller?.publish(isPlaying: false)
            play.completion(.finished(clean: play.log.isClean, frames: play.log.frameCount, worstGap: play.log.worstGap))
            return
        }
        active = play
    }

    /// Ends the play now. The object blinks out, goes home and comes back on the next frame.
    private func abort(with outcome: PlayOutcome, keepPlayingFlag: Bool = false) {
        guard let play = active else { return }
        active = nil
        link?.invalidate()
        link = nil
        if case .finished = outcome { controller?.publish(frameLog: play.log) }
        if !keepPlayingFlag { controller?.publish(isPlaying: false) }
        snapToken &+= 1
        let token = snapToken
        withoutActions {
            objectLayer.opacity = 0
            apply(progress: 0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0 / 60) { [weak self] in
            guard let self, self.snapToken == token else { return }
            self.withoutActions { self.objectLayer.opacity = 1 }
        }
        play.completion(outcome)
    }
}

struct StageRepresentable: NSViewRepresentable {
    let controller: StageController

    func makeNSView(context: Context) -> StageNSView {
        let view = StageNSView()
        view.controller = controller
        controller.register(view)
        return view
    }

    func updateNSView(_ view: StageNSView, context: Context) {
        view.controller = controller
        controller.register(view)
    }

    static func dismantleNSView(_ view: StageNSView, coordinator: ()) {
        view.cancelPlay()
        view.controller?.unregister(view)
    }
}

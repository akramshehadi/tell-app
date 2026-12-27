import SwiftUI
import TellCore

/// When each beat of the reveal happens, in seconds from the moment the screen appears.
struct RevealClock {
    static let stillness = 0.4
    static let bracketDuration = 0.18
    static let verdictFade = 0.12
    static let strokeInterval = 0.03

    let window: Double
    let rounds: Int

    var travelEnd: Double { Self.stillness + window }
    var gapAt: Double { travelEnd + 0.15 }
    var verdictAt: Double { gapAt + 0.25 }
    var strokesAt: Double { verdictAt + 0.2 }
    var specsAt: Double { strokesAt + Self.strokeInterval * Double(rounds) + 0.1 }
    var end: Double { specsAt + 0.15 }
}

/// Every y of the reveal, from the top down to a row of actions pinned to the bottom of the page.
/// The headline takes one of a few sizes by window width, never under the Logbook title's while the width allows; the gaps between the blocks then take whatever height is
/// left, the plate's rows most of all, so a short window squeezes the plate first and a tall one gives it the surplus.
struct RevealLayout {
    let headlineSize: CGFloat
    let headlineBase: CGFloat
    let noteBase: CGFloat
    let noteSize: CGFloat
    let tableY: CGFloat
    let tableHeight: CGFloat
    let plateLabelBase: CGFloat
    let aY: CGFloat
    let bY: CGFloat
    let axisY: CGFloat
    let tickLabelBase: CGFloat
    let specsBase: CGFloat
    let roundsBase: CGFloat
    let tallHeight: CGFloat
    let shortHeight: CGFloat
    let strokeBottom: CGFloat
    let actionsY: CGFloat
    let actionsHeight: CGFloat
    /// One when A and B stand side by side under the plate, two when they are stacked, A above B.
    let legendLines: Int

    var mid: CGFloat { (aY + bY) / 2 }
    var strokeTop: CGFloat { strokeBottom - tallHeight }

    static let legendFont = nsMono(12, .medium)
    static let legendLineHeight: CGFloat = 18

    /// The two specs stand side by side while each fits its half of the page whole; otherwise A is set above B, each on a full line.
    static func legendLines(page: Page, aText: String, bText: String) -> Int {
        let half = page.grid.w(6) - 40
        return [aText, bText].contains { textWidth($0, legendFont) > half } ? 2 : 1
    }

    /// `foot` replaces the action row with a bare strip of that height at the bottom, as on the saved card.
    init(page: Page, headlineFit: CGFloat, hasNote: Bool = false, foot: CGFloat? = nil, legendLines: Int = 1) {
        let h = page.height
        let room = ease(h, 540, 740)
        // The same action row and margin as the Limit result, so every result sits on the page the same way.
        let actionsHeight = foot == nil ? lerp(40, 48, room) : 0
        let bottom = foot ?? lerp(34, 46, room)
        let actionsY = h - bottom - actionsHeight
        let steps: [CGFloat] = page.width >= 1500
            ? [132, 104, DisplayLine.titleSize, DisplayLine.floorSize]
            : page.width >= 1000 ? [104, DisplayLine.titleSize, DisplayLine.floorSize] : [DisplayLine.titleSize, DisplayLine.floorSize]
        func make(_ size: CGFloat, _ t: CGFloat, _ extra: CGFloat) -> RevealLayout {
            RevealLayout(
                size: size, hasNote: hasNote, t: t, extra: extra, actionsY: actionsY, actionsHeight: actionsHeight,
                legendLines: legendLines)
        }
        for step in steps {
            let size = min(step, headlineFit)
            let least = make(size, 0, 0), most = make(size, 1, 0)
            guard least.stackBottom <= actionsY + 0.5 || step == steps.last else { continue }
            let span = most.stackBottom - least.stackBottom
            let t = span > 0 ? min(1, max(0, (actionsY - least.stackBottom) / span)) : 1
            self = make(size, t, max(0, actionsY - most.stackBottom))
            return
        }
        self = make(DisplayLine.floorSize, 0, 0)
    }

    /// Where the strokes end plus the gap to the actions: the whole stack, which the solver fits to the actions' y.
    private let stackBottom: CGFloat

    private init(
        size: CGFloat, hasNote: Bool, t: CGFloat, extra: CGFloat, actionsY: CGFloat, actionsHeight: CGFloat, legendLines: Int
    ) {
        self.legendLines = legendLines
        headlineSize = size
        headlineBase = DisplayLine.base(size: size)
        noteSize = DisplayLine.subtitleSize(t)
        noteBase = DisplayLine.subtitleBase(headlineBase: headlineBase, size: size, t)
        tableY = (hasNote ? noteBase + lerp(20, 30, t) : headlineBase + size * 0.21 + lerp(22, 36, t))
        tableHeight = lerp(70, 82, t)
        plateLabelBase = tableY + tableHeight + lerp(26, 38, t) + extra * 0.05
        aY = plateLabelBase + lerp(28, 42, t) + extra * 0.05
        // Far enough apart that the gap label sits between the rows without touching either.
        bY = aY + lerp(68, 120, t) + extra * 0.5
        axisY = bY + lerp(34, 42, t) + extra * 0.1
        tickLabelBase = axisY + 22
        specsBase = tickLabelBase + lerp(18, 34, t) + extra * 0.1
        roundsBase = specsBase + lerp(20, 34, t) + extra * 0.1 + CGFloat(legendLines - 1) * Self.legendLineHeight
        tallHeight = lerp(16, 32, t)
        shortHeight = lerp(8, 14, t)
        strokeBottom = roundsBase + lerp(8, 10, t) + tallHeight
        stackBottom = strokeBottom + lerp(14, 30, t) + extra * 0.1
        self.actionsY = actionsY
        self.actionsHeight = actionsHeight
    }
}

/// Reuses one plate while the entry and travel are the same; computing it scans the whole settle at 1 ms.
final class PlateCache {
    private var key: (UUID, CGFloat)?
    private var plate: PlateGeometry?
    private var reachKey: UUID?
    private var reachValue = 1.0

    /// How far past its end the motions go. Scanning for the peak is as slow as the plate, so it is kept per entry too.
    func reach(id: UUID, a: MotionSpec, b: MotionSpec) -> Double {
        if reachKey == id { return reachValue }
        reachValue = PlateGeometry.reach(a: a, b: b)
        reachKey = id
        return reachValue
    }

    func plate(id: UUID, a: MotionSpec, b: MotionSpec, travel: CGFloat) -> PlateGeometry {
        if let key, key == (id, travel), let plate { return plate }
        let fresh = PlateGeometry(a: a, b: b, exposureCount: 14, travel: Double(travel))
        key = (id, travel)
        plate = fresh
        return fresh
    }
}

/// Where the plate's rails sit: from clear of the A and B letters to clear of the End label, so the plate spans
/// the grid's full width whatever the window. A motion that overshoots its end gets a shorter span (`reach` above 1),
/// so its farthest exposure lands where End would have been and never past the right margin.
struct PlateAxis {
    let x0: CGFloat
    let travel: CGFloat
    var x1: CGFloat { x0 + travel }

    init(page: Page, reach: Double = 1) {
        let grid = page.grid
        x0 = grid.x(1) + 152
        travel = max(120, grid.right - 40 - x0) / CGFloat(max(reach, 1))
    }

    func x(_ offset: Double) -> CGFloat { x0 + CGFloat(offset) }
}

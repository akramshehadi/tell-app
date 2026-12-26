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

/// Every y of the reveal. The mockup is the design at a page 740 tall; shorter pages squeeze the gaps toward
/// the 540 pt minimum, and taller ones spread the extra over the plate and the gaps.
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

    var mid: CGFloat { (aY + bY) / 2 }
    var strokeTop: CGFloat { strokeBottom - tallHeight }

    init(page: Page, headlineFit: CGFloat, hasNote: Bool = false) {
        let h = page.height
        // Below the minimum the squeeze goes on a little, for a banner taking its share of the page.
        let c = max(-0.25, min(1, (h - 540) / 200))
        let extra = max(0, h - 740)
        func v(_ lo: CGFloat, _ hi: CGFloat, _ share: CGFloat = 0) -> CGFloat { lerp(lo, hi, c) + extra * share }

        headlineSize = min(headlineFit, 132, v(56, 132))
        headlineBase = 72 + headlineSize * 0.714
        tableHeight = v(72, 82)
        noteSize = v(14, 18)
        // The note sits below the headline's descenders; the table follows it instead of the headline.
        noteBase = headlineBase + headlineSize * 0.21 + v(14, 22)
        tableY = (hasNote ? noteBase : headlineBase) + v(hasNote ? 16 : 24, 28, 0.04)
        plateLabelBase = tableY + tableHeight + v(32, 38, 0.04)
        aY = plateLabelBase + v(30, 42, 0.04)
        bY = aY + v(hasNote ? 56 : 70, 104, 0.3)
        axisY = bY + v(34, 42, 0.1)
        tickLabelBase = axisY + 22
        specsBase = tickLabelBase + v(hasNote ? 22 : 26, 36, 0.1)
        roundsBase = specsBase + v(hasNote ? 22 : 26, 36, 0.1)
        tallHeight = v(20, 32)
        shortHeight = v(10, 14)
        strokeBottom = roundsBase + v(8, 10) + tallHeight
        actionsHeight = v(40, 48)
        actionsY = strokeBottom + v(14, 30, 0.12)
    }
}

/// Reuses one plate while the entry and travel are the same; computing it scans the whole settle at 1 ms.
final class PlateCache {
    private var key: (UUID, CGFloat)?
    private var plate: PlateGeometry?

    func plate(id: UUID, a: MotionSpec, b: MotionSpec, travel: CGFloat) -> PlateGeometry {
        if let key, key == (id, travel), let plate { return plate }
        let fresh = PlateGeometry(a: a, b: b, exposureCount: 14, travel: Double(travel))
        key = (id, travel)
        plate = fresh
        return fresh
    }
}

/// Where the plate's rails sit: the stage's own travel, centred.
struct PlateAxis {
    let x0: CGFloat
    let travel: CGFloat
    var x1: CGFloat { x0 + travel }

    init(page: Page) {
        travel = max(120, min(page.grid.content - 2 * 152, 800))
        x0 = (page.width - travel) / 2
    }

    func x(_ offset: Double) -> CGFloat { x0 + CGFloat(offset) }
}

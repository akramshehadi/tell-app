import SwiftUI
import TellCore

/// Every y of the Limit result. The mockup is the design at a page 740 tall; shorter pages squeeze the gaps
/// toward the 540 pt minimum.
struct LimitLayout {
    let headlineSize: CGFloat
    let headlineBase: CGFloat
    let detailBase: CGFloat
    /// The line on why a floor or ceiling result ended where it did; unused without one.
    let stoppedBase: CGFloat
    let tableY: CGFloat
    let tableHeight: CGFloat
    let labelBase: CGFloat
    let plotTop: CGFloat
    let plotBottom: CGFloat
    let tickBase: CGFloat
    let actionsY: CGFloat
    let actionsHeight: CGFloat

    static let postScript = "HelveticaNeue-Bold"
    private static let trackingPerPoint: CGFloat = -0.04

    /// The largest Bold that keeps `text` and its full stop on one line.
    static func fittingSize(_ text: String, width: CGFloat) -> CGFloat {
        let measured = hnWidth(text + ".", postScript, 100, tracking: trackingPerPoint * 100)
        return max(24, (100 * width / measured).rounded(.down))
    }

    static func tracking(for size: CGFloat) -> CGFloat { trackingPerPoint * size }

    init(page: Page, headlineFit: CGFloat, hasStopped: Bool = false) {
        let h = page.height
        let c = max(-0.25, min(1, (h - 540) / 200))
        func v(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { lerp(lo, hi, c) }

        headlineSize = min(headlineFit, 112, v(56, 112))
        headlineBase = 72 + headlineSize * 0.714
        detailBase = headlineBase + v(30, 44)
        stoppedBase = detailBase + v(19, 22)
        tableY = (hasStopped ? stoppedBase : detailBase) + v(22, 26)
        tableHeight = v(72, 82)
        labelBase = tableY + tableHeight + v(26, 32)
        plotTop = labelBase + v(14, 16)
        actionsHeight = v(40, 48)
        actionsY = h - actionsHeight - v(34, 46)
        tickBase = actionsY - v(18, 30)
        plotBottom = tickBase - 24
    }
}

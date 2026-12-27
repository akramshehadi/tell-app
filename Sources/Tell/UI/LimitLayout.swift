import SwiftUI
import TellCore

/// Every y of the Limit result. The mockup is the design at a page 740 tall; shorter pages squeeze the gaps
/// toward a page 540 pt tall, which the 640 pt window minimum never quite reaches.
struct LimitLayout {
    let headlineSize: CGFloat
    let headlineBase: CGFloat
    let detailSize: CGFloat
    let detailBase: CGFloat
    /// The sentence under the headline, broken into the lines that fit the page's width at `detailSize`.
    let detailLines: [String]
    let detailStep: CGFloat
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

    init(page: Page, headlineFit: CGFloat, summary: LimitSummary? = nil) {
        let h = page.height
        let c = max(-0.25, min(1, (h - 540) / 200))
        func v(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { lerp(lo, hi, c) }

        headlineSize = min(headlineFit, 112, max(DisplayLine.titleSize, v(DisplayLine.floorSize, 112)))
        headlineBase = DisplayLine.base(size: headlineSize)
        detailSize = DisplayLine.subtitleSize(c)
        detailBase = DisplayLine.subtitleBase(headlineBase: headlineBase, size: headlineSize, c)
        detailStep = detailSize * 1.3
        let size = detailSize, width = page.grid.content
        let lines = summary.map { DisplayLine.lines($0.detail, size: size, width: width) } ?? []
        detailLines = lines
        let detailEnd = detailBase + CGFloat(max(0, lines.count - 1)) * detailStep
        stoppedBase = detailEnd + v(19, 22)
        tableY = (summary?.stopped != nil ? stoppedBase : detailEnd) + v(22, 26)
        tableHeight = v(72, 82)
        labelBase = tableY + tableHeight + v(26, 32)
        plotTop = labelBase + v(14, 16)
        actionsHeight = v(40, 48)
        actionsY = h - actionsHeight - v(34, 46)
        tickBase = actionsY - v(18, 30)
        plotBottom = tickBase - 24
    }
}

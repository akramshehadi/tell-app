import SwiftUI

/// Every y on the Bench. The mockup is the design at a page 740 tall. Shorter pages first pull the choices
/// and Begin closer together, then drop the footnote, then lift the specs, and only then shrink the plot.
struct BenchLayout {
    static let plotMin: CGFloat = 96
    static let plotIdeal: CGFloat = 144
    static let plotMax: CGFloat = 260
    private static let designPlotTop: CGFloat = 244
    private static let footnoteReserve: CGFloat = 86

    /// How far the specs sit above their design place.
    let lift: CGFloat
    let ruleTop: CGFloat
    let plotTop: CGFloat
    let plotBottom: CGFloat
    let choiceLabelBase: CGFloat
    let tabsY: CGFloat
    let ruleY: CGFloat
    let beginY: CGFloat
    let beginHeight: CGFloat
    let sentenceBases: (CGFloat, CGFloat)
    /// Nil when there is no room for the footnote.
    let footnoteBase: CGFloat?

    /// Limit's note under the two tabs needs 21 pt more between the tabs and the plot's rule, which the plot gives up.
    static let limitNoteDrop: CGFloat = 21

    init(height h: CGFloat, limit: Bool = false) {
        let drop = limit ? Self.limitNoteDrop : 0
        let s = max(0, min(1, (h - 540) / 200))
        func v(_ compact: CGFloat, _ design: CGFloat) -> CGFloat { lerp(compact, design, s) }

        let labelOffset = v(40, 54), tabsOffset = v(50, 66), ruleOffset = v(132, 146)
        let beginOffset = v(24, 31)
        beginHeight = v(56, 65)
        let secondSentence = v(84, 96)
        // 24 pt stay clear below whichever ends lower, Begin or the second line of the sentence with its descenders.
        let tail = ruleOffset + max(beginOffset + beginHeight, secondSentence + 7) + v(24, 17)

        let room = h - Self.designPlotTop - tail
        let showFootnote = room - Self.footnoteReserve >= Self.plotIdeal
        var plot: CGFloat
        if showFootnote {
            plot = min(Self.plotMax, room - Self.footnoteReserve)
        } else {
            plot = min(Self.plotIdeal, room)
        }
        plot -= drop
        var up: CGFloat = 0
        if plot < Self.plotMin {
            up = min(30, Self.plotMin - plot)
            plot = max(64, plot + up)
        }
        lift = up
        ruleTop = 210 + drop - up
        plotTop = Self.designPlotTop + drop - up
        plotBottom = plotTop + plot
        choiceLabelBase = plotBottom + labelOffset
        tabsY = plotBottom + tabsOffset
        ruleY = plotBottom + ruleOffset
        beginY = ruleY + beginOffset
        sentenceBases = (ruleY + v(46, 54), ruleY + secondSentence)
        footnoteBase = showFootnote ? h - 28 : nil
    }
}

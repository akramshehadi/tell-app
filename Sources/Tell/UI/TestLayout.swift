import SwiftUI

/// Every y of the test screen. The mockup is the design at a page 740 tall; shorter pages squeeze the stage
/// and the letters first, taller ones give the extra to the stage.
struct TestLayout {
    let stageY: CGFloat = 72
    let stageHeight: CGFloat
    let lettersTop: CGFloat
    let lettersHeight: CGFloat
    let letterSize: CGFloat
    let keycapY: CGFloat
    let answersY: CGFloat
    let strokesY: CGFloat
    let strokesHeight: CGFloat
    let footerBase: CGFloat

    static let footerLineStep: CGFloat = 13

    var stageBottom: CGFloat { stageY + stageHeight }
    var letterBase: CGFloat { lettersTop + (lettersHeight + letterSize * 0.714) / 2 }
    var labelBase: CGFloat { keycapY + 16 }
    var questionBase: CGFloat { answersY + 44 }
    var captionBase: CGFloat { answersY + 86 }
    /// The line for a play that did not count, between the stage ruler and the play letters.
    var noticeBase: CGFloat { lettersTop - 14 }

    /// A footer note that needs a second line asks for it here, and the stage gives up that much height.
    init(height h: CGFloat, footerLines: Int = 1) {
        let c = max(-0.2, min(1, (h - 540) / 200))
        let extra = max(0, h - 740)
        func v(_ compact: CGFloat, _ design: CGFloat) -> CGFloat { lerp(compact, design, c) }

        // Everything under the stage keeps its size and the stage takes up what is left, so a short window shrinks
        // the stage first. The bottom margin is 24 pt and the strokes stand 24 pt clear of the answer captions.
        let gap = v(58, 60)
        lettersHeight = v(92, 152) + min(extra * 0.2, 24)
        letterSize = v(108, 172)
        let answersOffset = 14 + 24 + v(16, 24)
        let strokesGap = v(24, 34)
        strokesHeight = v(20, 28)
        let footerGap = v(22, 28)
        let below = gap + lettersHeight + answersOffset + 86 + strokesGap + strokesHeight + footerGap + CGFloat(footerLines - 1) * Self.footerLineStep
        // A tall window gives its spare height to the stage, until only about 40 pt of paper beyond the 24 pt margin
        // remain under the footer. Height never changes the slide's travel, which depends on the width alone.
        let lettersGain = min(extra * 0.2, 24)
        let stageGain = max(min(extra * 0.5, 80), extra - lettersGain - 40)
        stageHeight = max(80, min(v(120, 200) + stageGain, h - 24 - stageY - below))
        lettersTop = stageY + stageHeight + gap
        keycapY = lettersTop + lettersHeight + 14
        answersY = keycapY + 24 + v(16, 24)
        strokesY = answersY + 86 + strokesGap
        footerBase = strokesY + strokesHeight + footerGap
    }
}

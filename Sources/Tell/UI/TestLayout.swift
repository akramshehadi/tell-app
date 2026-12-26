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

    var stageBottom: CGFloat { stageY + stageHeight }
    var letterBase: CGFloat { lettersTop + (lettersHeight + letterSize * 0.714) / 2 }
    var labelBase: CGFloat { keycapY + 16 }
    var questionBase: CGFloat { answersY + 44 }
    var captionBase: CGFloat { answersY + 86 }

    init(height h: CGFloat) {
        let c = max(-0.2, min(1, (h - 540) / 200))
        let extra = max(0, h - 740)
        func v(_ compact: CGFloat, _ design: CGFloat) -> CGFloat { lerp(compact, design, c) }

        stageHeight = v(120, 200) + min(extra * 0.5, 80)
        lettersTop = stageY + stageHeight + v(44, 54)
        lettersHeight = v(104, 152) + min(extra * 0.2, 24)
        letterSize = v(118, 172)
        keycapY = lettersTop + lettersHeight + 14
        answersY = keycapY + 24 + v(16, 24)
        strokesY = answersY + 64 + v(30, 56)
        strokesHeight = v(20, 28)
        footerBase = strokesY + strokesHeight + v(22, 28)
    }
}

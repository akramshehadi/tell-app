import SwiftUI
import TellCore

/// The verdict as a display line: the largest Bold that keeps it on one line, then a vermilion full stop.
struct Headline {
    let verdict: Verdict
    let width: CGFloat

    var text: String {
        switch verdict {
        case .canTell: return "You can tell"
        case .tooClose: return "Too close to call"
        case .guessing: return "You were guessing"
        }
    }

    private static let postScript = "HelveticaNeue-Bold"
    /// Tracking is proportional to the size, so one measurement at 100 pt scales to any size.
    private static let trackingPerPoint: CGFloat = -0.04

    var fittingSize: CGFloat {
        let measured = hnWidth(text + ".", Self.postScript, 100, tracking: Self.trackingPerPoint * 100)
        return max(24, (100 * width / measured).rounded(.down))
    }

    func view(theme: Theme, layout: RevealLayout, x: CGFloat) -> some View {
        let size = layout.headlineSize
        let line = Text("\(Text(text).foregroundColor(theme.ink))\(Text(".").foregroundColor(theme.accent))")
        return cap(
            line.font(HN.f("Bold", size)).tracking(Self.trackingPerPoint * size), size: size, x: x,
            base: layout.headlineBase, lsb: bearing(String(text.prefix(1)), Self.postScript, size))
        .accessibilityAddTraits(.isHeader)
        .accessibilityLabel(text + ".")
    }
}

import SwiftUI
import TellCore

/// The band the stimulus plays in: a tint, registration marks at the two ends of the travel and a ruler
/// under it in true points. The moving object itself is drawn by the stage view laid over it.
struct StageBand: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let model: AppModel
    let layout: TestLayout

    var body: some View {
        let grid = page.grid
        let size = CGSize(width: grid.content, height: layout.stageHeight)
        let geometry = StageGeometry.layout(
            stimulus: model.draft.stimulus, size: size, objectSize: Theme.objectSize, reach: model.stageReach)
        let y = layout.stageY, h = layout.stageHeight, cy = y + h / 2
        let x0 = grid.margin + geometry.center.x
        let travel = geometry.travel
        let slide = model.draft.stimulus == .slide
        Surface {
            canvas { context, _ in
                context.fill(Path(CGRect(x: grid.margin, y: y, width: grid.content, height: h)), with: .color(theme.band))
                context.stroke(
                    Path(CGRect(x: grid.margin + 0.5, y: y + 0.5, width: grid.content - 1, height: h - 1)), with: .color(theme.hair),
                    lineWidth: 1)
                guard slide else { return }
                for x in [x0, x0 + travel] {
                    context.stroke(seg(x, y - 8, x, y + h), with: .color(theme.mute), lineWidth: 1)
                    context.stroke(seg(x - 12, cy, x + 12, cy), with: .color(theme.mute), lineWidth: 1)
                    context.stroke(Path(ellipseIn: CGRect(x: x - 8, y: cy - 8, width: 16, height: 16)), with: .color(theme.mute), lineWidth: 1)
                }
                for tick in TravelRuler(travel: Double(travel)).ticks {
                    let x = x0 + CGFloat(tick.offset)
                    context.stroke(
                        seg(x, y + h, x, y + h + (tick.isMajor ? 12 : 5)), with: .color(tick.isMajor ? theme.ink : theme.mute), lineWidth: 1)
                }
            }
            StageRepresentable(controller: model.stage)
                .frame(width: grid.content, height: h)
                .offset(x: grid.margin, y: y)
            label("Stage  \u{00B7}  \(model.draft.stimulus.rawValue)", theme, x: grid.margin + 14, base: y + 22, size: 9.5)
                .accessibilityHidden(true)
            if let rate = model.stage.refreshRate {
                label(
                    "Display \(Int(rate.rounded())) Hz", theme, x: grid.right - 14 - 200, base: y + 22, size: 9.5, width: 200,
                    trailing: true
                ).accessibilityHidden(true)
            }
            if slide { rulerLabels(x0: x0, travel: travel, base: y + h + 26, grid: grid) }
        }
    }

    private func rulerLabels(x0: CGFloat, travel: CGFloat, base: CGFloat, grid: Grid) -> some View {
        Surface {
            label("Travel, pt", theme, x: grid.margin, base: base, size: 9.5)
            ForEach(TravelRuler(travel: Double(travel)).labels, id: \.offset) { tick in
                cap(
                    tick.text, mono(9.5), size: 9.5, color: theme.mute, x: x0 + CGFloat(tick.offset) - 30, base: base, width: 60,
                    centered: true)
            }
        }
        .accessibilityHidden(true)
    }
}

/// A play control: the big letter is the key. Playing is drawn inverted, so nothing moves.
struct LetterCell: View {
    @Environment(\.theme) private var theme

    let letter: String
    let keyName: String
    let keyWidth: CGFloat
    let x: CGFloat, w: CGFloat
    let layout: TestLayout
    let playing: Bool
    let played: Bool
    let enabled: Bool
    let focus: FocusID
    let action: () -> Void

    var body: some View {
        let isX = letter == "X"
        let fill: Color = isX ? theme.accent : theme.ink
        let glyph: Color = playing ? (isX ? theme.onAccent : theme.onInk) : (isX ? theme.accent : theme.ink)
        let h = layout.lettersHeight
        Surface {
            PlacedButton(
                id: "play-\(letter.lowercased())", x: x, y: layout.lettersTop, w: w, h: h, enabled: enabled, label: "Play \(letter)",
                hint: "Plays motion \(isX ? "X, the unknown one" : letter) on the stage.",
                value: playing ? "Playing" : (played ? "Played" : "Not played yet"), focus: focus, action: action
            ) {
                if playing {
                    rect(0, 0, w, h, fill)
                } else {
                    rect(0, 0, w, 1, theme.ink)
                    rect(0, h - 1, w, 1, theme.hair)
                }
                // No tracking: on one glyph it only narrows the text box, and a render clips the glyph's foot to it.
                cap(
                    letter, HN.f("Bold", layout.letterSize), size: layout.letterSize, color: glyph, x: 16,
                    base: (h + layout.letterSize * 0.714) / 2, tracking: 0,
                    lsb: bearing(letter, "HelveticaNeue-Bold", layout.letterSize))
                if played || playing {
                    let size: CGFloat = 11
                    let text = playing ? "PLAYING" : "PLAYED"
                    // On the filled tile the word and its square take the glyph's colour, which is the one that reads on the fill.
                    let ink: Color = playing ? glyph : fill
                    let width = hnWidth(text, "HelveticaNeue-Medium", size, tracking: 1.6)
                    rect(w - 16 - width - 8 - 8, 12 + 1, 8, 8, ink)
                    label(text, theme, x: w - 16 - width - 1.6, base: 12 + 9, size: size, color: playing ? glyph : nil, width: width + 1.6, trailing: true)
                }
            }
            label("Play \(letter)", theme, x: x + 16, base: layout.labelBase, size: 10.5, color: theme.ink, bold: true)
                .accessibilityHidden(true)
            keycap(keyName, theme, x: x + w - keyWidth, y: layout.keycapY, w: keyWidth).accessibilityHidden(true)
        }
    }
}

/// One answer: an outlined button with its text and arrow. Disabled is the same shape at 30% ink. `emphasis` is the
/// default choice of a pair, drawn as an ink tile.
struct AnswerControl: View {
    @Environment(\.theme) private var theme

    let id: String
    let text: String
    let arrow: String
    let x: CGFloat, y: CGFloat, w: CGFloat
    let enabled: Bool
    let hint: String
    var emphasis = false
    /// A pair of controls passes the smaller of their two fitted sizes so both labels match.
    var textSize: CGFloat?
    let focus: FocusID
    let action: () -> Void

    /// A one-letter arrow is set large; a key name such as Esc is a small grey hint, as on an action row.
    private static func isKeyName(_ arrow: String) -> Bool { arrow.count > 1 }

    private static func arrowWidth(_ arrow: String) -> CGFloat {
        isKeyName(arrow) ? textWidth(arrow, NSFont.systemFont(ofSize: 11, weight: .medium)) : hnWidth(arrow, "HelveticaNeue-Medium", 26)
    }

    /// The text gives way to the arrow at the right before it can run into it.
    static func fittedSize(_ text: String, arrow: String, w: CGFloat) -> CGFloat {
        var size: CGFloat = 28
        while size > 16 {
            let room = w - 22 - 12 - 22 - arrowWidth(arrow)
            if hnWidth(text, "HelveticaNeue-Bold", size, tracking: -0.5 * size / 28) <= room { break }
            size -= 1
        }
        return size
    }

    var body: some View {
        let color = enabled ? theme.ink : theme.ink.opacity(0.3)
        // The stronger treatment is the inverted tile of a playing letter: ink fill, paper text.
        let ink = emphasis ? theme.onInk : color
        PlacedButton(id: id, x: x, y: y, w: w, h: 64, enabled: enabled, label: text, hint: hint, focus: focus, action: action) {
            if emphasis {
                rect(0, 0, w, 64, theme.ink)
            } else {
                frameRect(0, 0, w, 64, color, enabled ? 2 : 1)
            }
            let size = textSize ?? Self.fittedSize(text, arrow: arrow, w: w)
            cap(withX(text, theme, ink).font(HN.f("Bold", size)).tracking(-0.5 * size / 28), size: size, x: 22, base: 44)
            if Self.isKeyName(arrow) {
                shortcutHint(arrow, theme, x: 0, base: 44, width: w - 22, color: emphasis ? theme.onInk.opacity(0.6) : nil)
            } else {
                cap(arrow, HN.f("Medium", 26), size: 26, color: ink, x: 0, base: 44, width: w - 22, trailing: true)
            }
        }
    }
}

/// Progress as strokes: answered are heavy, the current one is vermilion, the rest hairline. Never right or wrong.
/// Tell has one stroke per round at the grid pitch; Limit has up to 40 rounds, so its slots are packed at a fortieth
/// of the content width.
struct ProgressStrokes: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let count: Int
    let done: Int
    let y: CGFloat
    let height: CGFloat
    var packed = false

    var body: some View {
        let grid = page.grid
        let pitch = packed ? grid.content / CGFloat(count) : grid.pitch
        let weight: CGFloat = packed && pitch < 12 ? 3 : 4
        Surface {
            ForEach(0..<count, id: \.self) { index in
                let finished = index < done, current = index == done
                rect(
                    grid.margin + (packed ? 0 : grid.x(1) - grid.margin) + CGFloat(index) * pitch, y,
                    finished || current ? weight : 1, height,
                    finished ? theme.ink : (current ? theme.accent : theme.faint))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(packed ? "\(done) rounds answered" : "\(done) of \(count) answered")
    }
}

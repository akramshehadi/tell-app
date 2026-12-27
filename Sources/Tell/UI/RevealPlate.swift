import SwiftUI
import TellCore

/// The exposure plate: two rows of 40 pt squares left at equal steps in time, so they bunch where a motion
/// slows. Drawn from one phase value, so it can run, be skipped to its end or be rendered still.
struct RevealPlate: View {
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page

    let a: MotionSpec
    let b: MotionSpec
    /// The stage travel the test was played on; the gap in points is read against it, whatever width the plate has.
    let travel: Double
    let plate: PlateGeometry
    let axis: PlateAxis
    let layout: RevealLayout
    let clock: RevealClock
    let phase: Double

    private let size = Theme.objectSize

    /// The ruler counts the stage's own points, the ones the gap is quoted in, and is stretched to the plate's width.
    private var ruler: TravelRuler { TravelRuler(travel: travel) }
    /// A motion that overshoots goes on past the end of the travel, and the ruler goes on with it to the furthest reach.
    private var reachRuler: TravelRuler { TravelRuler(travel: travel * PlateGeometry.reach(a: a, b: b)) }
    private var pointScale: Double { Double(axis.travel) / max(travel, 1) }

    var body: some View {
        let grid = page.grid
        let travelled = min(max(phase - RevealClock.stillness, 0), plate.window)
        let reveal = ease(phase, clock.gapAt, clock.gapAt + 0.05)
        // The dashed square is its own mark: once it appears, the exposure it would sit on gives way to it.
        let shown = reveal > 0 ? plate.gapMark : nil
        let rows: [(MotionSpec, PlateGeometry.Track, CGFloat, Color, Double?)] = [
            (a, plate.a, layout.aY, theme.amber, shown?.aOffset), (b, plate.b, layout.bY, theme.blue, shown?.bOffset),
        ]
        let growth = ease(phase, clock.gapAt, clock.gapAt + RevealClock.bracketDuration)
        Surface {
            // The interval belongs to the label, so it is set under it; Start and End keep the label's own line, clear of it.
            label("Exposures", theme, x: grid.x(1), base: layout.plateLabelBase - 12, size: 9.5, color: theme.ink, bold: true)
            label(
                "One every \(Int((plate.exposureInterval * 1000).rounded())) ms", theme, x: grid.x(1),
                base: layout.plateLabelBase, size: 9)
            label("Start", theme, x: axis.x0 - 40, base: layout.plateLabelBase - 12, size: 9, width: 80, centered: true)
            label("End", theme, x: axis.x1 - 40, base: layout.plateLabelBase - 12, size: 9, width: 80, centered: true)
            canvas { context, _ in
                drawRails(context)
                for (spec, track, y, colour, mark) in rows { drawRow(context, spec, track, y, colour, travelled, avoiding: mark) }
                if let mark = shown { drawGap(context, mark, growth: growth) }
                drawTravelScale(context)
            }
            letter("A", y: layout.aY, color: theme.amber)
            letter("B", y: layout.bY, color: theme.blue)
            travelLabels
            if let mark = plate.gapMark { gapNote(mark).opacity(reveal) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    // MARK: Drawing

    private func box(_ x: CGFloat, _ cy: CGFloat) -> Path {
        Path(CGRect(x: x - size / 2, y: cy - size / 2, width: size, height: size))
    }

    private func drawRails(_ context: GraphicsContext) {
        for x in [axis.x0, axis.x1] {
            context.stroke(seg(x, layout.plateLabelBase + 5, x, layout.bY + 38), with: .color(theme.faint), lineWidth: 1)
        }
        for y in [layout.aY, layout.bY] {
            context.stroke(seg(axis.x0, y, axis.x1, y), with: .color(theme.hair), lineWidth: 1)
        }
    }

    private func drawRow(
        _ context: GraphicsContext, _ spec: MotionSpec, _ track: PlateGeometry.Track, _ y: CGFloat, _ colour: Color,
        _ travelled: Double, avoiding mark: Double?
    ) {
        // Exposures that would only overprint the last one are left out, so a settling motion is not a solid bar.
        let drawn = track.drawn(avoiding: mark)
        let last = drawn.count - 1
        for (position, index) in drawn.enumerated() where track.times[index] <= travelled + 1e-9 {
            let path = box(axis.x(track.offsets[index]), y)
            if index == track.offsets.count - 1 {
                context.fill(path, with: .color(colour))
            } else {
                let strength = 0.28 + (0.62 - 0.28) * Double(position) / Double(max(last - 1, 1))
                context.fill(path, with: .color(colour.opacity(strength)))
                context.stroke(path, with: .color(colour.opacity(0.95)), lineWidth: 1)
            }
        }
        // While it is still travelling the object itself leads its own exposures.
        if travelled < plate.window {
            context.fill(box(axis.x(spec.progress(at: travelled) * Double(axis.travel)), y), with: .color(colour))
        }
    }

    private func drawGap(_ context: GraphicsContext, _ mark: PlateGeometry.GapMark, growth: Double) {
        let xa = axis.x(mark.aOffset), xb = axis.x(mark.bOffset)
        let dash = StrokeStyle(lineWidth: 1.5, dash: [4, 3])
        context.stroke(box(xa, layout.aY), with: .color(theme.amber), style: dash)
        context.stroke(box(xb, layout.bY), with: .color(theme.blue), style: dash)
        guard mark.distance >= 1 else { return }
        let left = min(xa, xb) + size / 2, right = max(xa, xb) + size / 2
        let end = left + (right - left) * growth
        let mid = layout.mid
        let top = layout.aY + size / 2 + 3, bottom = layout.bY - size / 2 - 3
        let drop = StrokeStyle(lineWidth: 1, dash: [2, 2])
        context.stroke(seg(xa + size / 2, top, xa + size / 2, mid), with: .color(theme.accent), style: drop)
        context.stroke(seg(xb + size / 2, bottom, xb + size / 2, mid), with: .color(theme.accent), style: drop)
        var bracket = seg(left, mid, end, mid)
        bracket.addPath(seg(left, mid - 7, left, mid + 7))
        if growth >= 1 { bracket.addPath(seg(right, mid - 7, right, mid + 7)) }
        context.stroke(bracket, with: .color(theme.accent), lineWidth: 2)
    }

    private func drawTravelScale(_ context: GraphicsContext) {
        let reachEnd = axis.x(reachRuler.travel * pointScale)
        context.stroke(seg(axis.x0, layout.axisY, max(axis.x1, reachEnd), layout.axisY), with: .color(theme.ink), lineWidth: 1)
        for tick in reachRuler.ticks {
            let x = axis.x(tick.offset * pointScale)
            context.stroke(
                seg(x, layout.axisY, x, layout.axisY + (tick.isMajor ? 8 : 4)), with: .color(theme.ink), lineWidth: 1)
        }
    }

    // MARK: Text

    private func letter(_ text: String, y: CGFloat, color: Color) -> some View {
        cap(
            text, HN.f("Bold", 56), size: 56, color: color, x: page.grid.x(1), base: y + 20,
            lsb: bearing(text, "HelveticaNeue-Bold", 56))
        .accessibilityHidden(true)
    }

    private var travelLabels: some View {
        ZStack(alignment: .topLeading) {
            label("Travel, pt", theme, x: page.grid.x(1), base: layout.tickLabelBase, size: 9)
            ForEach(ruler.labels + reachRuler.labels.filter { $0.offset > travel + 50 && !$0.text.hasSuffix("pt") }, id: \.offset) { tick in
                cap(
                    tick.text, mono(9), size: 9, color: theme.mute, x: axis.x(tick.offset * pointScale) - 25, base: layout.tickLabelBase,
                    width: 50, centered: true)
            }
        }
        .accessibilityHidden(true)
    }

    /// Beside the bracket, on whichever side has room before the Start or End rule. When even the smallest size
    /// does not fit on one line it is set on two, the position first and the time under it.
    private func gapNote(_ mark: PlateGeometry.GapMark) -> some View {
        let text = gapText
        let font = "HelveticaNeue-Bold"
        let left = min(axis.x(mark.aOffset), axis.x(mark.bOffset)) + size / 2
        let right = max(axis.x(mark.aOffset), axis.x(mark.bOffset)) + size / 2
        let rightRoom = axis.x1 - 12 - (right + 16), leftRoom = left - 16 - (axis.x0 + 12)
        let onRight = hnWidth(text, font, 14, tracking: 0.1) <= rightRoom || rightRoom >= leftRoom
        let room = max(40, onRight ? rightRoom : leftRoom)
        var fontSize: CGFloat = 14
        while fontSize > 11, hnWidth(text, font, fontSize, tracking: 0.1) > room { fontSize -= 0.5 }
        let lines = hnWidth(text, font, fontSize, tracking: 0.1) <= room
            ? [text]
            : (text.components(separatedBy: ", at ").count == 2
                ? [text.components(separatedBy: ", at ")[0], "at " + text.components(separatedBy: ", at ")[1]] : [text])
        let width = (lines.map { hnWidth($0, font, fontSize, tracking: 0.1) }.max() ?? 0).rounded(.up) + 2
        return ZStack(alignment: .topLeading) {
            ForEach(lines.indices, id: \.self) { row in
                cap(
                    lines[row], HN.n("Bold", fontSize), size: fontSize, color: theme.accent,
                    x: onRight ? right + 16 : left - 16 - width,
                    base: layout.mid + 5 + (lines.count == 2 ? (row == 0 ? -9 : 9) : 0), tracking: 0.1, width: width,
                    trailing: !onRight)
            }
        }
        .accessibilityHidden(true)
    }

    /// The figures of the Largest gap table, not of the nearest exposure pair, so the two always agree.
    private var gapText: String {
        plate.gap.maxDifference * travel < 1 ? "Less than a point apart" : ResultText.gapLine(plate.gap, travel: travel)
    }

    private var description: String {
        let points = plate.gap.maxDifference * travel
        let gap = plate.gapMark == nil ? "" : (points < 1
            ? "The two are never a full point apart."
            : "Furthest apart at \(Int((plate.gap.time * 1000).rounded())) milliseconds, \(ResultText.gapPoints(plate.gap, travel: travel)) points, \(String(format: "%.1f", plate.gap.maxDifference * 100)) percent of the travel.")
        return "Exposure plate. Row A and row B each show up to 14 exposures at equal steps in time, one every \(Int((plate.exposureInterval * 1000).rounded())) milliseconds, over \(Int((plate.window * 1000).rounded())) milliseconds, along a travel of \(Int(travel)) points. \(gap)"
    }
}

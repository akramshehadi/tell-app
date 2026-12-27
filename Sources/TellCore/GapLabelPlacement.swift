import Foundation

/// Where the Bench chart's "Furthest apart" label may stand, decided the same way every time: no backing, so it
/// has to sit where nothing is drawn.
public enum GapLabelPlacement {
    public struct Box: Equatable, Sendable {
        public var x: Double, y: Double, width: Double, height: Double
        public var maxX: Double { x + width }
        public var maxY: Double { y + height }

        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }

        func inflated(by amount: Double) -> Box {
            Box(x: x - amount, y: y - amount, width: width + 2 * amount, height: height + 2 * amount)
        }

        func contains(_ other: Box) -> Bool { other.x >= x && other.y >= y && other.maxX <= maxX && other.maxY <= maxY }
        func intersects(_ other: Box) -> Bool { x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY }
        func contains(x px: Double, y py: Double) -> Bool { px >= x && px <= maxX && py >= y && py <= maxY }
    }

    /// Points between the drop line, or the gap, and the label.
    public static let offset = 8.0
    /// Points kept between the label and a dotted level line or an axis label.
    public static let clearance = 4.0
    /// Half a curve's stroke and a point to spare.
    public static let curveClearance = 2.0

    /// The label's box, or nil when no candidate qualifies. The candidates are tried in a fixed order: right of the
    /// drop line centred on the gap, left of it, then right and above the gap, right and below, left and above,
    /// left and below. The first one inside `plot`, clear of every level line and avoided box, and crossed by
    /// neither curve wins. `gapTop` and `gapBottom` are the two curves' y at the gap, top being the smaller.
    public static func place(
        size: (width: Double, height: Double), plot: Box, dropX: Double, gapTop: Double, gapBottom: Double, levels: [Double],
        avoiding: [Box], curves: [[(x: Double, y: Double)]]
    ) -> Box? {
        let right = dropX + offset, left = dropX - offset - size.width
        let centred = (gapTop + gapBottom) / 2 - size.height / 2
        let above = gapTop - offset - size.height, below = gapBottom + offset
        let candidates = [(right, centred), (left, centred), (right, above), (right, below), (left, above), (left, below)]
        for (x, y) in candidates {
            let box = Box(x: x, y: y, width: size.width, height: size.height)
            guard plot.contains(box) else { continue }
            guard !levels.contains(where: { $0 > box.y - clearance && $0 < box.maxY + clearance }) else { continue }
            guard !avoiding.contains(where: { $0.inflated(by: clearance).intersects(box) }) else { continue }
            guard !curves.contains(where: { crosses($0, box.inflated(by: curveClearance)) }) else { continue }
            return box
        }
        return nil
    }

    /// Whether the polyline passes through `box`, sampled at least once a point along its length.
    private static func crosses(_ curve: [(x: Double, y: Double)], _ box: Box) -> Bool {
        guard var from = curve.first else { return false }
        if box.contains(x: from.x, y: from.y) { return true }
        for to in curve.dropFirst() {
            let steps = max(1, Int(hypot(to.x - from.x, to.y - from.y).rounded(.up)))
            for step in 1...steps {
                let f = Double(step) / Double(steps)
                if box.contains(x: from.x + (to.x - from.x) * f, y: from.y + (to.y - from.y) * f) { return true }
            }
            from = to
        }
        return false
    }
}

import Foundation

/// Everything the reveal and the saved card need to draw the plate, so both draw the same thing.
/// Offsets are in points along the travel; times are in seconds from the start.
public struct PlateGeometry: Equatable, Sendable {
    public struct Track: Equatable, Sendable {
        public let times: [Double]
        public let offsets: [Double]

        /// The exposures worth drawing, as indexes: each at least `minimumSeparation` from the last one drawn, so a
        /// motion that settles does not overprint itself into a bar. The first and the final resting one always stay.
        public var drawn: [Int] {
            guard let last = offsets.indices.last else { return [] }
            var kept = [0]
            for index in 1..<max(last, 1) where abs(offsets[index] - offsets[kept[kept.count - 1]]) >= PlateGeometry.minimumSeparation {
                kept.append(index)
            }
            if last > 0 { kept.append(last) }
            return kept
        }
    }

    /// Points on the plate below which one exposure would sit on the last.
    public static let minimumSeparation = 2.0

    /// The exposure nearest the largest gap. Both tracks share one time grid, so one index serves both.
    public struct GapMark: Equatable, Sendable {
        public let index: Int
        public let time: Double
        public let aOffset: Double
        public let bOffset: Double
        public var distance: Double { abs(aOffset - bOffset) }
    }

    /// How far past the end of the travel either motion goes, as a multiple of the travel: 1 when neither overshoots.
    public static func reach(a: MotionSpec, b: MotionSpec) -> Double {
        1 + max(0, a.peakOvershoot, b.peakOvershoot)
    }

    /// The plate's travel when its far peak must stay inside `room`: the travel itself, shrunk by the reach.
    public static func fittedTravel(room: Double, a: MotionSpec, b: MotionSpec) -> Double {
        room / reach(a: a, b: b)
    }

    public let window: Double
    /// Seconds between one exposure and the next. Zero when there are fewer than two.
    public let exposureInterval: Double
    public let a: Track
    public let b: Track
    public let gap: Gap
    /// Nil only when `exposureCount` is below 1.
    public let gapMark: GapMark?

    public init(a specA: MotionSpec, b specB: MotionSpec, exposureCount: Int = 14, travel: Double) {
        let gap = GapAnalysis.gap(specA, specB)
        window = gap.window
        self.gap = gap
        let count = max(exposureCount, 0)
        exposureInterval = count > 1 ? gap.window / Double(count - 1) : 0
        let times = count > 1 ? (0..<count).map { gap.window * Double($0) / Double(count - 1) } : Array(repeating: 0.0, count: count)
        func track(_ spec: MotionSpec) -> Track {
            Track(
                times: times,
                offsets: GapAnalysis.exposures(spec, count: count, window: gap.window).map { $0 * travel })
        }
        a = track(specA)
        b = track(specB)
        if count > 0 {
            let raw = count > 1 && gap.window > 0 ? (gap.time / gap.window * Double(count - 1)).rounded() : 0
            let index = min(max(Int(raw), 0), count - 1)
            gapMark = GapMark(index: index, time: times[index], aOffset: a.offsets[index], bOffset: b.offsets[index])
        } else {
            gapMark = nil
        }
    }
}

import Foundation

/// Everything the reveal and the saved card need to draw the plate, so both draw the same thing.
/// Offsets are in points along the travel; times are in seconds from the start.
public struct PlateGeometry: Equatable, Sendable {
    public struct Track: Equatable, Sendable {
        public let times: [Double]
        public let offsets: [Double]

        /// The exposures worth drawing, as indexes: each at least `minimumSeparation` from the last one drawn, so a
        /// motion that settles does not overprint itself into a bar. The first and the final resting one always stay.
        public var drawn: [Int] { drawn(avoiding: nil) }

        /// `drawn` without any exposure that would sit within `minimumSeparation` of `mark`, the dashed square of the
        /// gap, which is its own mark and not one of the regular exposures.
        public func drawn(avoiding mark: Double?) -> [Int] {
            guard let last = offsets.indices.last else { return [] }
            var kept = [0]
            for index in 1..<max(last, 1) where abs(offsets[index] - offsets[kept[kept.count - 1]]) >= PlateGeometry.minimumSeparation {
                kept.append(index)
            }
            if last > 0 { kept.append(last) }
            guard let mark else { return kept }
            return kept.filter { abs(offsets[$0] - mark) >= PlateGeometry.minimumSeparation }
        }
    }

    /// Points on the plate below which one exposure would sit on the last.
    public static let minimumSeparation = 2.0

    /// Both motions at the moment of the largest gap, which falls between exposures, so it is its own mark and its
    /// distance is the labelled one.
    public struct GapMark: Equatable, Sendable {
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
    /// Nil only when `exposureCount` is below 1, which draws no plate at all.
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
            gapMark = GapMark(
                time: gap.time, aOffset: specA.progress(at: gap.time) * travel, bOffset: specB.progress(at: gap.time) * travel)
        } else {
            gapMark = nil
        }
    }
}

import Foundation

struct FrameLog {
    struct Frame {
        let target: Double
        let progress: Double
    }

    var frames: [Frame] = []

    var gaps: [Double] {
        zip(frames, frames.dropFirst()).map { $1.target - $0.target }
    }

    static func isDropped(gap: Double, refreshInterval: Double) -> Bool {
        gap > 1.5 * refreshInterval
    }

    func droppedFrameCount(refreshInterval: Double) -> Int {
        gaps.filter { FrameLog.isDropped(gap: $0, refreshInterval: refreshInterval) }.count
    }
}

func median(_ xs: [Double]) -> Double {
    if xs.isEmpty { return 0 }
    let s = xs.sorted()
    return s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
}

struct GapAnalysis {
    let duration: Double
    let frameTimes: [Double]
    let maxGapTime: Double
    let maxGapFraction: Double
    let travel: Double

    var maxGapPoints: Double { maxGapFraction * travel }

    init(a: Curve, b: Curve, frameInterval: Double, travel: Double) {
        duration = max(a.settleTime, b.settleTime)
        let n = Int((duration / frameInterval).rounded(.up))
        frameTimes = (0...n).map { Double($0) * frameInterval }
        var best = (t: 0.0, gap: 0.0)
        for t in frameTimes {
            let g = abs(a.progress(at: t) - b.progress(at: t))
            if g > best.gap { best = (t, g) }
        }
        maxGapTime = best.t
        maxGapFraction = best.gap
        self.travel = travel
    }
}

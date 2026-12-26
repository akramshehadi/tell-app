import Foundation

public struct FrameLog: Sendable {
    public let expectedInterval: Double
    public private(set) var frameCount = 0
    public private(set) var lateFrames = 0
    public private(set) var worstGap = 0.0
    private var previous: Double?

    public init(expectedInterval: Double) {
        self.expectedInterval = expectedInterval
    }

    public mutating func record(timestamp: Double) {
        guard timestamp.isFinite else { return }
        frameCount += 1
        if let previous {
            let gap = timestamp - previous
            worstGap = max(worstGap, gap)
            if gap > 1.5 * expectedInterval { lateFrames += 1 }
        }
        previous = timestamp
    }

    public var isClean: Bool { lateFrames == 0 }
}

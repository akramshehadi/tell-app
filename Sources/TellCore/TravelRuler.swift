import Foundation

/// The ruler under a travel in points: a tick every 10 pt, a longer one every 100 pt, a number at each long one.
/// The stage and the reveal plate both use it, so the two always read the same.
public struct TravelRuler: Equatable, Sendable {
    public struct Tick: Equatable, Sendable {
        public let offset: Double
        public let isMajor: Bool
    }

    public struct Label: Equatable, Sendable {
        public let offset: Double
        public let text: String
    }

    public let travel: Double

    public init(travel: Double) {
        self.travel = max(0, travel.isFinite ? travel : 0)
    }

    public var ticks: [Tick] {
        (0...Int(travel / 10)).map { Tick(offset: Double($0) * 10, isMajor: $0 % 10 == 0) }
    }

    /// `0, 100, 200 ...` and, last, the end value with its unit. A hundred closer than 50 pt to the end gives way to it.
    public var labels: [Label] {
        let wholeHundreds = Int(travel / 100)
        let endsOnLabel = Int(travel) % 100 == 0 && Double(Int(travel)) == travel
        var labels = (0...wholeHundreds).map { Label(offset: Double($0) * 100, text: "\($0 * 100)") }
        guard travel >= 50 else { return labels }
        if !endsOnLabel {
            if let last = labels.last, last.offset > 0, travel - last.offset < 50 { labels.removeLast() }
            labels.append(Label(offset: travel, text: "\(Int(travel.rounded())) pt"))
        } else {
            labels[labels.count - 1] = Label(offset: travel, text: "\(Int(travel)) pt")
        }
        return labels
    }
}

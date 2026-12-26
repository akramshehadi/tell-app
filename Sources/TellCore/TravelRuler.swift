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

    /// `0, 100, 200 ...`. When the travel is itself a multiple of 100 its end label carries the unit.
    public var labels: [Label] {
        let count = Int(travel / 100)
        let endsOnLabel = Int(travel) % 100 == 0
        return (0...count).map { index in
            Label(
                offset: Double(index) * 100,
                text: index == count && endsOnLabel && index > 0 ? "\(index * 100) pt" : "\(index * 100)")
        }
    }
}

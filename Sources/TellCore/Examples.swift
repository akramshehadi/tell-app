import Foundation

public struct Example: Equatable, Identifiable, Sendable {
    public let name: String
    public let aText: String
    public let bText: String

    public var id: String { name }

    public init(name: String, aText: String, bText: String) {
        self.name = name
        self.aText = aText
        self.bText = bText
    }
}

public enum Examples {
    /// The first entry is what a first launch shows.
    public static let all: [Example] = [
        Example(name: "50 ms apart",
                aText: "cubic-bezier(0.4, 0, 0.2, 1) 300ms",
                bText: "cubic-bezier(0.4, 0, 0.2, 1) 350ms"),
        Example(name: "Snappy or smooth",
                aText: ".snappy",
                bText: ".smooth"),
        Example(name: "A little more bounce",
                aText: ".spring(response: 0.35, dampingFraction: 0.8)",
                bText: ".spring(response: 0.35, dampingFraction: 0.7)"),
        Example(name: "Standard curve or ease-out",
                aText: "cubic-bezier(0.4, 0, 0.2, 1) 300ms",
                bText: "ease-out 300ms"),
        Example(name: "Can anyone tell? (10 ms)",
                aText: "cubic-bezier(0.4, 0, 0.2, 1) 300ms",
                bText: "cubic-bezier(0.4, 0, 0.2, 1) 310ms"),
    ]
}

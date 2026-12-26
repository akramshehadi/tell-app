import Foundation

public struct LogEntry: Identifiable, Equatable, Codable, Sendable {
    public enum Kind: Equatable, Codable, Sendable {
        case tell(a: MotionSpec, b: MotionSpec, aText: String, bText: String, result: TellResult)
        case limit(reference: MotionSpec, referenceText: String, result: LimitResult)
    }

    public let id: UUID
    public let date: Date
    public let kind: Kind
    public let stimulus: String                 // "slide", "sheet", "scale"
    public let refreshRate: Double
    /// The stage travel in points when the test began. Missing in entries kept before it was recorded.
    public let travelPoints: Double?

    /// What the stage travelled before the travel was recorded.
    public static let defaultTravel = 800.0

    /// Every gap in points and in percent of the travel is worked out against this, so a window of another
    /// width never changes a kept result.
    public var travel: Double { travelPoints ?? Self.defaultTravel }

    public init(
        id: UUID = UUID(), date: Date = Date(), kind: Kind, stimulus: String, refreshRate: Double, travelPoints: Double? = nil
    ) {
        self.travelPoints = travelPoints
        self.id = id
        self.date = date
        self.kind = kind
        self.stimulus = stimulus
        self.refreshRate = refreshRate
    }
}

public enum LogbookError: Error, Equatable, Sendable {
    /// The file was written by a newer version of Tell and must not be overwritten.
    case readOnly
}

public struct Logbook: Equatable, Codable, Sendable {
    public static let currentVersion = 1

    public private(set) var entries: [LogEntry]          // newest first
    public private(set) var recoveredFromCorruption = false
    public private(set) var isFromNewerVersion = false

    public init(entries: [LogEntry] = []) {
        self.entries = entries
    }

    private enum CodingKeys: String, CodingKey { case version, entries }

    private struct Header: Decodable { let version: Int }
    private struct LenientEntries: Decodable { let entries: [LogEntry] }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        entries = try container.decode([LogEntry].self, forKey: .entries)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.currentVersion, forKey: .version)
        try container.encode(entries, forKey: .entries)
    }

    public mutating func add(_ e: LogEntry) {
        guard !isFromNewerVersion, !entries.contains(where: { $0.id == e.id }) else { return }
        entries.insert(e, at: 0)
    }

    public mutating func remove(id: UUID) -> LogEntry? {
        guard !isFromNewerVersion, let index = entries.firstIndex(where: { $0.id == id }) else { return nil }
        return entries.remove(at: index)
    }

    /// Puts an entry back where its date says it belongs.
    public mutating func insert(_ e: LogEntry) {
        guard !isFromNewerVersion, !entries.contains(where: { $0.id == e.id }) else { return }
        let index = entries.firstIndex { $0.date < e.date } ?? entries.endIndex
        entries.insert(e, at: index)
    }

    public static func load(from url: URL) -> Logbook {
        guard FileManager.default.fileExists(atPath: url.path) else { return Logbook() }
        guard let data = try? Data(contentsOf: url),
              let header = try? JSONDecoder().decode(Header.self, from: data),
              header.version >= 1 else {
            return quarantine(url)
        }
        if header.version > currentVersion {
            var book = Logbook(entries: (try? JSONDecoder().decode(LenientEntries.self, from: data))?.entries ?? [])
            book.isFromNewerVersion = true
            return book
        }
        guard let book = try? JSONDecoder().decode(Logbook.self, from: data) else { return quarantine(url) }
        return book
    }

    public func save(to url: URL) throws {
        guard !isFromNewerVersion else { throw LogbookError.readOnly }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: url, options: .atomic)
    }

    /// Moves a file we cannot read aside so the next save does not destroy it.
    private static func quarantine(_ url: URL) -> Logbook {
        let directory = url.deletingLastPathComponent()
        let stamp = Int(Date().timeIntervalSince1970)
        var target = directory.appendingPathComponent("logbook.corrupt-\(stamp).json")
        var counter = 1
        while FileManager.default.fileExists(atPath: target.path) {
            target = directory.appendingPathComponent("logbook.corrupt-\(stamp)-\(counter).json")
            counter += 1
        }
        try? FileManager.default.moveItem(at: url, to: target)
        var book = Logbook()
        book.recoveredFromCorruption = true
        return book
    }
}

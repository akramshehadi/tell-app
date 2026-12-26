import XCTest
@testable import TellCore

final class LogbookTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("tell-tests-\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private var fileURL: URL { directory.appendingPathComponent("nested/logbook.json") }

    private let a = MotionSpec.spring(response: 0.35, dampingRatio: 0.8)
    private let b = MotionSpec.spring(response: 0.30, dampingRatio: 0.8)

    private func tellEntry(at seconds: TimeInterval) -> LogEntry {
        let result = TellResult(
            correct: 11, rounds: 12, pValue: 13.0 / 4096, verdict: .canTell,
            gap: GapAnalysis.gap(a, b), medianAnswerSeconds: 2.5)
        return LogEntry(
            date: Date(timeIntervalSinceReferenceDate: seconds),
            kind: .tell(a: a, b: b, aText: ".spring(response: 0.35, dampingFraction: 0.8)", bText: "spring 0.30", result: result),
            stimulus: "slide", refreshRate: 120)
    }

    private func limitEntry(at seconds: TimeInterval) -> LogEntry {
        let result = LimitResult(threshold: 0.09, dimension: .duration, trials: 22, reversals: 8, hitCeiling: false, hitFloor: false)
        return LogEntry(
            date: Date(timeIntervalSinceReferenceDate: seconds),
            kind: .limit(reference: a, referenceText: ".smooth", result: result),
            stimulus: "sheet", refreshRate: 60)
    }

    func testTravelIsKeptAndOldEntriesFallBackToEightHundred() throws {
        let plain = tellEntry(at: 1)
        XCTAssertNil(plain.travelPoints)
        XCTAssertEqual(plain.travel, 800)
        let measured = LogEntry(
            date: plain.date, kind: plain.kind, stimulus: "slide", refreshRate: 120, travelPoints: 612)
        XCTAssertEqual(measured.travel, 612)
        let data = try JSONEncoder().encode(measured)
        XCTAssertEqual(try JSONDecoder().decode(LogEntry.self, from: data).travel, 612)

        // An entry written before the field existed has no `travelPoints` key at all.
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(plain)) as? [String: Any])
        object.removeValue(forKey: "travelPoints")
        let old = try JSONDecoder().decode(LogEntry.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(old.travelPoints)
        XCTAssertEqual(old.travel, 800)
    }

    func testAddPutsNewestFirstAndRemoveReturnsTheEntry() {
        var book = Logbook()
        let first = tellEntry(at: 100), second = limitEntry(at: 200)
        book.add(first)
        book.add(second)
        XCTAssertEqual(book.entries.map(\.id), [second.id, first.id])
        XCTAssertEqual(book.remove(id: second.id), second)
        XCTAssertNil(book.remove(id: second.id))
        XCTAssertEqual(book.entries, [first])
    }

    func testInsertRestoresByDateOrderForUndo() {
        var book = Logbook()
        let oldest = tellEntry(at: 100), middle = limitEntry(at: 200), newest = tellEntry(at: 300)
        for entry in [oldest, middle, newest] { book.add(entry) }
        let removed = book.remove(id: middle.id)!
        book.insert(removed)
        XCTAssertEqual(book.entries.map(\.date), [newest.date, middle.date, oldest.date])
        let removedNewest = book.remove(id: newest.id)!
        book.insert(removedNewest)
        XCTAssertEqual(book.entries.first?.id, newest.id)
        let removedOldest = book.remove(id: oldest.id)!
        book.insert(removedOldest)
        XCTAssertEqual(book.entries.last?.id, oldest.id)
        book.insert(oldest)
        XCTAssertEqual(book.entries.count, 3, "Inserting an entry that is already there changes nothing")
    }

    func testRoundTripThroughDisk() throws {
        var book = Logbook()
        book.add(tellEntry(at: 100.123456))
        book.add(limitEntry(at: 200.5))
        try book.save(to: fileURL)
        let loaded = Logbook.load(from: fileURL)
        XCTAssertEqual(loaded, book)
        XCTAssertFalse(loaded.recoveredFromCorruption)
        XCTAssertFalse(loaded.isFromNewerVersion)
    }

    func testFileCarriesVersionOne() throws {
        try Logbook().save(to: fileURL)
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL)) as? [String: Any]
        XCTAssertEqual(json?["version"] as? Int, 1)
        XCTAssertNotNil(json?["entries"])
    }

    func testSaveCreatesTheDirectoryAndOverwritesAtomically() throws {
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.deletingLastPathComponent().path))
        var book = Logbook()
        book.add(tellEntry(at: 1))
        try book.save(to: fileURL)
        book.add(limitEntry(at: 2))
        try book.save(to: fileURL)
        XCTAssertEqual(Logbook.load(from: fileURL).entries.count, 2)
        let siblings = try FileManager.default.contentsOfDirectory(atPath: fileURL.deletingLastPathComponent().path)
        XCTAssertEqual(siblings, ["logbook.json"])
    }

    func testMissingFileGivesAnEmptyLogbook() {
        let book = Logbook.load(from: fileURL)
        XCTAssertEqual(book.entries, [])
        XCTAssertFalse(book.recoveredFromCorruption)
        XCTAssertFalse(book.isFromNewerVersion)
    }

    func testCorruptFileIsRenamedAndAnEmptyLogbookReturned() throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let garbage = Data("{ this is not json".utf8)
        try garbage.write(to: fileURL)
        let book = Logbook.load(from: fileURL)
        XCTAssertEqual(book.entries, [])
        XCTAssertTrue(book.recoveredFromCorruption)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        let names = try FileManager.default.contentsOfDirectory(atPath: fileURL.deletingLastPathComponent().path)
        XCTAssertEqual(names.count, 1)
        let name = try XCTUnwrap(names.first)
        XCTAssertTrue(name.hasPrefix("logbook.corrupt-") && name.hasSuffix(".json"), name)
        let kept = try Data(contentsOf: fileURL.deletingLastPathComponent().appendingPathComponent(name))
        XCTAssertEqual(kept, garbage, "The bad file is kept, not deleted")
        // A save after recovery writes a fresh file next to it.
        try book.save(to: fileURL)
        XCTAssertFalse(Logbook.load(from: fileURL).recoveredFromCorruption)
    }

    func testValidJSONOfTheWrongShapeCountsAsCorrupt() throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        for text in ["[]", "{}", "{\"version\": 1}", "{\"version\": 1, \"entries\": [{\"id\": 3}]}", "{\"version\": 0, \"entries\": []}"] {
            try Data(text.utf8).write(to: fileURL)
            XCTAssertTrue(Logbook.load(from: fileURL).recoveredFromCorruption, text)
        }
    }

    func testRepeatedCorruptionKeepsEveryBadFile() throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        for _ in 0..<3 {
            try Data("nope".utf8).write(to: fileURL)
            _ = Logbook.load(from: fileURL)
        }
        let names = try FileManager.default.contentsOfDirectory(atPath: fileURL.deletingLastPathComponent().path)
        XCTAssertEqual(names.count, 3)
    }

    func testNewerVersionIsReadOnlyAndNeverOverwritten() throws {
        var book = Logbook()
        book.add(tellEntry(at: 100))
        try book.save(to: fileURL)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: fileURL)) as? [String: Any])
        json["version"] = 2
        json["futureField"] = "something new"
        let newer = try JSONSerialization.data(withJSONObject: json)
        try newer.write(to: fileURL)

        var loaded = Logbook.load(from: fileURL)
        XCTAssertTrue(loaded.isFromNewerVersion)
        XCTAssertFalse(loaded.recoveredFromCorruption)
        XCTAssertEqual(loaded.entries.count, 1)
        XCTAssertThrowsError(try loaded.save(to: fileURL)) { XCTAssertEqual($0 as? LogbookError, .readOnly) }
        loaded.add(limitEntry(at: 300))
        XCTAssertNil(loaded.remove(id: loaded.entries[0].id))
        XCTAssertEqual(loaded.entries.count, 1, "Read-only means no edits")
        XCTAssertEqual(try Data(contentsOf: fileURL), newer)
    }

    func testNewerVersionWithEntriesWeCannotReadIsStillKept() throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let newer = Data("{\"version\": 9, \"entries\": [{\"shape\": \"unknown\"}]}".utf8)
        try newer.write(to: fileURL)
        let loaded = Logbook.load(from: fileURL)
        XCTAssertTrue(loaded.isFromNewerVersion)
        XCTAssertEqual(loaded.entries, [])
        XCTAssertEqual(try Data(contentsOf: fileURL), newer)
    }
}

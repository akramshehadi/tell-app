import XCTest
@testable import TellCore

final class LogTextTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int, month: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private let gap = Gap(maxDifference: 0.1, time: 0.1, window: 0.4)

    private func tellEntry(correct: Int = 11, rounds: Int = 12, verdict: Verdict = .canTell, at: Date) -> LogEntry {
        let a = MotionSpec.bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.3)
        let result = TellResult(
            correct: correct, rounds: rounds, pValue: 0.003, verdict: verdict, gap: gap, medianAnswerSeconds: 2)
        return LogEntry(
            date: at, kind: .tell(a: a, b: a, aText: "ease-out 300ms", bText: "ease-out 350ms", result: result),
            stimulus: "slide", refreshRate: 60)
    }

    private func limitEntry(_ result: LimitResult, at: Date) -> LogEntry {
        LogEntry(
            date: at, kind: .limit(reference: .bezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1, duration: 0.35), referenceText: ".snappy", result: result),
            stimulus: "slide", refreshRate: 60)
    }

    func testDateIsDayMonthYearAndTime() {
        XCTAssertEqual(LogText.dateTime(date(26, 14, 5), now: date(30, 9, 0), calendar: calendar), "26 Dec 2026, 14:05")
        XCTAssertEqual(LogText.dateTime(date(2, 9, 3, month: 3), now: date(30, 9, 0), calendar: calendar), "2 Mar 2026, 09:03")
    }

    func testTodayAndYesterdayGetWordsAndNothingElseDoes() {
        let now = date(26, 15, 0)
        XCTAssertEqual(LogText.dateTime(date(26, 14, 5), now: now, calendar: calendar), "Today, 14:05")
        XCTAssertEqual(LogText.dateTime(date(25, 23, 59), now: now, calendar: calendar), "Yesterday, 23:59")
        XCTAssertEqual(LogText.dateTime(date(24, 10, 0), now: now, calendar: calendar), "24 Dec 2026, 10:00")
    }

    func testDayAndIsoDay() {
        XCTAssertEqual(LogText.day(date(6, 1, 0), calendar: calendar), "6 Dec 2026")
        XCTAssertEqual(LogText.isoDay(date(6, 1, 0), calendar: calendar), "2026-12-06")
    }

    func testTellRow() {
        let row = LogText.row(for: tellEntry(at: date(26, 14, 5)), now: date(30, 0, 0), calendar: calendar)
        XCTAssertEqual(
            row, LogText.Row(
                date: "26 Dec 2026, 14:05", result: "You can tell.", specA: "ease-out 300ms", specB: "ease-out 350ms",
                count: "11 of 12", chance: "0.3%"))
    }

    func testLimitRowsForMeasuredFloorAndCeiling() {
        func row(_ result: LimitResult) -> LogText.Row {
            LogText.row(for: limitEntry(result, at: date(26, 14, 5)), now: date(30, 0, 0), calendar: calendar)
        }
        let measured = row(LimitResult(threshold: 0.089, dimension: .duration, trials: 20, reversals: 8, hitCeiling: false, hitFloor: false))
        XCTAssertEqual(measured.result, "You can feel 8.9%.")
        XCTAssertEqual(measured.specA, ".snappy")
        XCTAssertEqual(measured.specB, "A, duration changed")
        XCTAssertEqual(measured.chance, "\u{2013}")
        XCTAssertEqual(measured.count, "20 rounds")
        let floor = row(LimitResult(threshold: 0.005, dimension: .bounce, trials: 24, reversals: 3, hitCeiling: false, hitFloor: true))
        XCTAssertEqual(floor.result, "Below 0.5%.")
        XCTAssertEqual(floor.specB, "A, bounce changed")
        XCTAssertEqual(floor.chance, "\u{2013}")
        let ceiling = row(LimitResult(threshold: 1, dimension: .duration, trials: 12, reversals: 0, hitCeiling: true, hitFloor: false))
        XCTAssertEqual(ceiling.result, "Not felt at 100%.")
    }

    func testChanceIsAPercentageWithOnePrecisionAndAFloor() {
        XCTAssertEqual(Stats.chancePercent(0.003), "0.3%")
        XCTAssertEqual(Stats.chancePercent(0.39), "39%")
        XCTAssertEqual(Stats.chancePercent(0.073), "7.3%")
        XCTAssertEqual(Stats.chancePercent(0.0999), "10%")
        XCTAssertEqual(Stats.chancePercent(0.0002441), "under 0.1%")
        XCTAssertEqual(Stats.chancePercent(0.0009), "under 0.1%")
        XCTAssertEqual(Stats.chancePercent(0.001), "0.1%")
        XCTAssertEqual(Stats.chancePercent(1), "100%")
        XCTAssertEqual(Stats.chancePercent(.nan), "100%")
    }

    func testCardFileNameFollowsTheHeadlineAndTheDate() {
        XCTAssertEqual(LogText.cardFileName(for: tellEntry(at: date(26, 14, 5)), calendar: calendar), "Tell, You can tell, 2026-12-26.png")
        let guess = tellEntry(correct: 6, verdict: .guessing, at: date(1, 9, 0))
        XCTAssertEqual(LogText.cardFileName(for: guess, calendar: calendar), "Tell, You were guessing, 2026-12-01.png")
        let limit = limitEntry(
            LimitResult(threshold: 0.089, dimension: .duration, trials: 20, reversals: 8, hitCeiling: false, hitFloor: false),
            at: date(26, 8, 0))
        XCTAssertEqual(LogText.cardFileName(for: limit, calendar: calendar), "Tell, You can feel 8.9%, 2026-12-26.png")
    }
}

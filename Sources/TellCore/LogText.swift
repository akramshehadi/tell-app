import Foundation

/// What the Logbook and the saved card print about an entry. Dates take the calendar and the current time as
/// arguments so the words `Today` and `Yesterday` can be tested.
public enum LogText {
    public struct Row: Equatable, Sendable {
        public let date: String
        public let result: String
        public let specA: String
        public let specB: String
        public let count: String
        /// The chance of doing this well by guessing, as a percentage. An en dash for Limit, which has no such chance.
        public let chance: String
    }

    private static func formatter(_ format: String, calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter
    }

    /// `26 Dec 2026, 14:05`, with `Today` or `Yesterday` for the day.
    public static func dateTime(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let time = formatter("HH:mm", calendar: calendar).string(from: date)
        if calendar.isDate(date, inSameDayAs: now) { return "Today, \(time)" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday, \(time)"
        }
        return formatter("d MMM yyyy, HH:mm", calendar: calendar).string(from: date)
    }

    /// `26 Dec 2026`.
    public static func day(_ date: Date, calendar: Calendar = .current) -> String {
        formatter("d MMM yyyy", calendar: calendar).string(from: date)
    }

    /// `2026-12-26`.
    public static func isoDay(_ date: Date, calendar: Calendar = .current) -> String {
        formatter("yyyy-MM-dd", calendar: calendar).string(from: date)
    }

    public static func sentence(_ verdict: Verdict) -> String { headline(verdict) + "." }

    /// The verdict as the display line, without its full stop.
    public static func headline(_ verdict: Verdict) -> String {
        switch verdict {
        case .canTell: return "You can tell"
        case .tooClose: return "Too close to call"
        case .guessing: return "You were guessing"
        }
    }

    /// The display line of an entry, without its full stop.
    public static func headline(of entry: LogEntry) -> String {
        switch entry.kind {
        case let .tell(_, _, _, _, result): return headline(result.verdict)
        case let .limit(reference, _, result): return LimitText.summary(result, reference: reference).headline
        }
    }

    public static func row(for entry: LogEntry, now: Date = Date(), calendar: Calendar = .current) -> Row {
        let date = dateTime(entry.date, now: now, calendar: calendar)
        switch entry.kind {
        case let .tell(_, _, aText, bText, result):
            return Row(
                date: date, result: sentence(result.verdict), specA: aText, specB: bText,
                count: "\(result.correct) of \(result.rounds)", chance: Stats.chancePercent(result.pValue))
        case let .limit(reference, referenceText, result):
            let summary = LimitText.summary(result, reference: reference)
            let name = result.dimension.rawValue
            let text: String
            switch summary.outcome {
            case .measured: text = "\(LimitText.percentText(result.threshold)) \(name)"
            case .floor: text = "< \(Format.trimmed(LimitText.floorPercent, 1))% \(name)"
            case .ceiling: text = summary.headline
            }
            return Row(
                date: date, result: text, specA: referenceText, specB: "A, \(name) changed",
                count: "\(result.trials) rounds", chance: "\u{2013}")
        }
    }

    /// `Tell, You can tell, 2026-12-26.png`, with anything a file name cannot hold taken out.
    public static func cardFileName(for entry: LogEntry, calendar: Calendar = .current) -> String {
        let forbidden = CharacterSet(charactersIn: "/:\\")
        let title = headline(of: entry).components(separatedBy: forbidden).joined()
        return "Tell, \(title), \(isoDay(entry.date, calendar: calendar)).png"
    }
}

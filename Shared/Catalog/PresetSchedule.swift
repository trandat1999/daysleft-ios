import Foundation

enum PresetSchedule {
    /// Next occurrence of a catalog preset. February 29 lands on February 28 in a non-leap year.
    /// A preset with a date list uses the first listed date not yet past, or none once the list has run out.
    static func nextDate(preset: CatalogPreset, now: Date, calendar: Calendar) -> Date? {
        if !preset.dates.isEmpty {
            let today = calendar.startOfDay(for: now)
            return preset.dates.lazy.compactMap { parseDay($0, calendar: calendar) }.first { $0 >= today }
        }
        switch preset.dateRule {
        case .fixedAnnual:
            guard let month = preset.month, let day = preset.day else { return nil }
            return nextAnnual(month: month, day: day, now: now, calendar: calendar)
        case .fixedDate:
            return parseDay(preset.date, calendar: calendar)
        case .nthWeekday:
            guard let month = preset.month, let nth = preset.nth, let weekday = preset.weekday else { return nil }
            return nextNthWeekday(month: month, nth: nth, isoWeekday: weekday, now: now, calendar: calendar)
        case .unknown:
            return nil
        }
    }

    static func countMode(_ raw: String) -> CountMode {
        CountMode(rawValue: raw) ?? .countdown
    }

    static func repeatRule(_ raw: String) -> RepeatRule {
        RepeatRule(rawValue: raw) ?? .none
    }

    private static func nextAnnual(month: Int, day: Int, now: Date, calendar: Calendar) -> Date? {
        let year = calendar.component(.year, from: now)
        let today = calendar.startOfDay(for: now)
        for offset in 0...1 {
            guard let candidate = dayInYear(year + offset, month: month, day: day, calendar: calendar) else { continue }
            if candidate >= today { return candidate }
        }
        return dayInYear(year + 2, month: month, day: day, calendar: calendar)
    }

    private static func dayInYear(_ year: Int, month: Int, day: Int, calendar: Calendar) -> Date? {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1
        guard let start = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: start) else { return nil }
        let resolvedDay = min(day, range.count)
        components.day = resolvedDay
        return calendar.date(from: components)
    }

    private static func nextNthWeekday(
        month: Int,
        nth: Int,
        isoWeekday: Int,
        now: Date,
        calendar: Calendar
    ) -> Date? {
        let year = calendar.component(.year, from: now)
        let today = calendar.startOfDay(for: now)
        for offset in 0...1 {
            if let candidate = nthWeekday(year: year + offset, month: month, nth: nth, isoWeekday: isoWeekday, calendar: calendar),
               candidate >= today {
                return candidate
            }
        }
        return nthWeekday(year: year + 2, month: month, nth: nth, isoWeekday: isoWeekday, calendar: calendar)
    }

    /// `isoWeekday` is 1 = Monday … 7 = Sunday. `nth` is 1…5, or -1 for the last match.
    static func nthWeekday(
        year: Int,
        month: Int,
        nth: Int,
        isoWeekday: Int,
        calendar: Calendar
    ) -> Date? {
        guard isoWeekday >= 1, isoWeekday <= 7 else { return nil }
        let appleWeekday = isoWeekday == 7 ? 1 : isoWeekday + 1
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1
        guard let start = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: start) else { return nil }
        let matches = range.compactMap { day -> Date? in
            var parts = DateComponents()
            parts.year = year
            parts.month = month
            parts.day = day
            guard let date = calendar.date(from: parts) else { return nil }
            return calendar.component(.weekday, from: date) == appleWeekday ? date : nil
        }
        if nth == -1 { return matches.last }
        guard nth >= 1, nth <= matches.count else { return nil }
        return matches[nth - 1]
    }

    private static func parseDay(_ raw: String?, calendar: Calendar) -> Date? {
        guard let raw else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: raw).map { calendar.startOfDay(for: $0) }
    }
}

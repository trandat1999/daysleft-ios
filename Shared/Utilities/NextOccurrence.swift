import Foundation

/// Next time an event occurs. A non-repeating event keeps its original date,
/// even after that date has passed.
///
/// Yearly February 29 moves to February 28 in a non-leap year. Monthly dates
/// that do not exist (31 January → February) clamp to the last valid day.
/// Lunar rules repeat on the same lunar day; see `LunarCalendar`.
enum NextOccurrence {
    static func date(
        original: Date,
        rule: RepeatRule,
        includesTime: Bool,
        now: Date,
        calendar: Calendar
    ) -> Date {
        switch rule {
        case .none:
            return normalized(original, includesTime: includesTime, calendar: calendar)
        case .yearly:
            return nextYearly(original: original, includesTime: includesTime, now: now, calendar: calendar)
        case .monthly:
            return nextMonthly(original: original, includesTime: includesTime, now: now, calendar: calendar)
        case .lunarYearly:
            return nextLunarYearly(original: original, includesTime: includesTime, now: now, calendar: calendar, timeZoneHours: lunarTimeZoneHours)
        case .lunarMonthly:
            return nextLunarMonthly(original: original, includesTime: includesTime, now: now, calendar: calendar, timeZoneHours: lunarTimeZoneHours)
        }
    }

    /// Hours east of UTC for lunar dates, from the device region. Tests call the lunar functions directly.
    static var lunarTimeZoneHours: Double { LunarCalendar.deviceTimeZoneHours }

    /// Same lunar day and month every lunar year. A day 30 in a 29-day month falls on the 29th,
    /// and a leap month the year does not have falls on the regular month of that number.
    static func nextLunarYearly(
        original: Date,
        includesTime: Bool,
        now: Date,
        calendar: Calendar,
        timeZoneHours: Double
    ) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: original)
        let lunar = LunarCalendar.lunarDate(for: solar(parts), timeZoneHours: timeZoneHours)
        let boundary = normalized(original, includesTime: includesTime, calendar: calendar)
        let threshold = includesTime ? now : calendar.startOfDay(for: now)
        let endYear = max(lunar.year, calendar.component(.year, from: now)) + 2
        for year in lunar.year...endYear {
            var target = lunar
            target.year = year
            let day = LunarCalendar.solarDay(for: target, timeZoneHours: timeZoneHours)
            let candidate = build(day, parts: parts, includesTime: includesTime, calendar: calendar)
            if candidate >= boundary && candidate >= threshold {
                return candidate
            }
        }
        return boundary
    }

    /// Same lunar day every lunar month, leap months included.
    static func nextLunarMonthly(
        original: Date,
        includesTime: Bool,
        now: Date,
        calendar: Calendar,
        timeZoneHours: Double
    ) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: original)
        let start = solar(parts)
        let lunarDay = LunarCalendar.lunarDate(for: start, timeZoneHours: timeZoneHours).day
        let boundary = normalized(original, includesTime: includesTime, calendar: calendar)
        let threshold = includesTime ? now : calendar.startOfDay(for: now)
        let months = max(2, Int(threshold.timeIntervalSince(boundary) / 86_400 / 29.5) + 3)
        for month in LunarCalendar.monthStarts(from: start, count: months, timeZoneHours: timeZoneHours) {
            let day = LunarCalendar.solarDay(julianDay: month.start + min(lunarDay, month.length) - 1)
            let candidate = build(day, parts: parts, includesTime: includesTime, calendar: calendar)
            if candidate >= boundary && candidate >= threshold {
                return candidate
            }
        }
        return boundary
    }

    private static func solar(_ parts: DateComponents) -> SolarDay {
        SolarDay(year: parts.year ?? 2000, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    private static func build(_ day: SolarDay, parts: DateComponents, includesTime: Bool, calendar: Calendar) -> Date {
        build(
            year: day.year,
            month: day.month,
            day: day.day,
            hour: includesTime ? (parts.hour ?? 0) : 0,
            minute: includesTime ? (parts.minute ?? 0) : 0,
            includesTime: includesTime,
            calendar: calendar
        )
    }

    private static func nextYearly(
        original: Date,
        includesTime: Bool,
        now: Date,
        calendar: Calendar
    ) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: original)
        let startYear = parts.year ?? calendar.component(.year, from: now)
        let endYear = max(startYear, calendar.component(.year, from: now)) + 1
        let boundary = normalized(original, includesTime: includesTime, calendar: calendar)
        let threshold = includesTime ? now : calendar.startOfDay(for: now)

        for year in startYear...endYear {
            let candidate = build(
                year: year,
                month: parts.month ?? 1,
                day: parts.day ?? 1,
                hour: includesTime ? (parts.hour ?? 0) : 0,
                minute: includesTime ? (parts.minute ?? 0) : 0,
                includesTime: includesTime,
                calendar: calendar
            )
            if candidate >= boundary && candidate >= threshold {
                return candidate
            }
        }

        return build(
            year: endYear + 1,
            month: parts.month ?? 1,
            day: parts.day ?? 1,
            hour: includesTime ? (parts.hour ?? 0) : 0,
            minute: includesTime ? (parts.minute ?? 0) : 0,
            includesTime: includesTime,
            calendar: calendar
        )
    }

    private static func nextMonthly(
        original: Date,
        includesTime: Bool,
        now: Date,
        calendar: Calendar
    ) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: original)
        var year = parts.year ?? calendar.component(.year, from: now)
        var month = parts.month ?? 1
        let boundary = normalized(original, includesTime: includesTime, calendar: calendar)
        let threshold = includesTime ? now : calendar.startOfDay(for: now)
        let hour = includesTime ? (parts.hour ?? 0) : 0
        let minute = includesTime ? (parts.minute ?? 0) : 0
        let day = parts.day ?? 1

        for _ in 0..<600 {
            let candidate = build(
                year: year,
                month: month,
                day: day,
                hour: hour,
                minute: minute,
                includesTime: includesTime,
                calendar: calendar
            )
            if candidate >= boundary && candidate >= threshold {
                return candidate
            }
            month += 1
            if month > 12 {
                month = 1
                year += 1
            }
        }

        return boundary
    }

    private static func normalized(_ date: Date, includesTime: Bool, calendar: Calendar) -> Date {
        includesTime ? date : calendar.startOfDay(for: date)
    }

    /// Builds a date, clamping the day downward until the calendar accepts it.
    /// February 29 on a common year therefore becomes February 28, not March 1.
    private static func build(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int,
        includesTime: Bool,
        calendar: Calendar
    ) -> Date {
        var day = day
        while day >= 1 {
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day
            components.hour = hour
            components.minute = minute
            components.second = 0
            if let date = calendar.date(from: components) {
                let resolved = calendar.dateComponents([.year, .month, .day], from: date)
                if resolved.year == year && resolved.month == month && resolved.day == day {
                    return includesTime ? date : calendar.startOfDay(for: date)
                }
            }
            day -= 1
        }

        return calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .now
    }
}

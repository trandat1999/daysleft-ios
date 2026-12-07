import Foundation

struct DateMathResult: Equatable, Sendable {
    var direction: CountDirection
    /// The date the count is measured against: the next occurrence, or the
    /// original date when the mode counts upward from the start.
    var referenceDate: Date
    var totalDays: Int
    var years: Int
    var months: Int
    /// Day remainder after years and months, not the total day count.
    var componentDays: Int
    var weeks: Int
    var hours: Int
    var minutes: Int
    var showsLiveTimer: Bool
}

enum DateMath {
    static func evaluate(
        targetDate: Date,
        includesTime: Bool,
        mode: CountMode,
        repeatRule: RepeatRule,
        now: Date,
        calendar: Calendar = .current
    ) -> DateMathResult {
        let occurrence = NextOccurrence.date(
            original: targetDate,
            rule: repeatRule,
            includesTime: includesTime,
            now: now,
            calendar: calendar
        )

        let anchor = measurementAnchor(
            original: targetDate,
            occurrence: occurrence,
            mode: mode,
            repeatRule: repeatRule
        )
        let direction = direction(
            for: anchor,
            now: now,
            includesTime: includesTime,
            mode: mode,
            repeatRule: repeatRule,
            calendar: calendar
        )

        let reference = includesTime ? anchor : calendar.startOfDay(for: anchor)
        let intervalEnd = showsIntervalEnd(direction: direction, reference: reference, now: now, includesTime: includesTime, calendar: calendar)
        let components = breakdown(from: intervalEnd.earlier, to: intervalEnd.later, includesTime: includesTime, calendar: calendar)
        let liveTimer = includesTime
            && direction == .left
            && anchor.timeIntervalSince(now) > 0
            && anchor.timeIntervalSince(now) <= 86_400

        return DateMathResult(
            direction: direction,
            referenceDate: reference,
            totalDays: components.totalDays,
            years: components.years,
            months: components.months,
            componentDays: components.componentDays,
            weeks: components.totalDays / 7,
            hours: components.hours,
            minutes: components.minutes,
            showsLiveTimer: liveTimer
        )
    }

    static func evaluate(
        snapshot: EventSnapshot,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> DateMathResult {
        evaluate(
            targetDate: snapshot.targetDate,
            includesTime: snapshot.includesTime,
            mode: snapshot.mode,
            repeatRule: snapshot.repeatRule,
            now: now,
            calendar: calendar
        )
    }

    /// Fraction of the span from `start` to `end` that has elapsed by `now`.
    static func progress(from start: Date, to end: Date, now: Date) -> Double {
        let span = end.timeIntervalSince(start)
        guard span > 0 else { return now >= end ? 1 : 0 }
        return min(1, max(0, now.timeIntervalSince(start) / span))
    }

    private static func measurementAnchor(
        original: Date,
        occurrence: Date,
        mode: CountMode,
        repeatRule: RepeatRule
    ) -> Date {
        switch mode {
        case .countUp:
            return original
        case .countdown:
            return occurrence
        case .auto:
            return repeatRule == .none ? original : occurrence
        }
    }

    private static func direction(
        for anchor: Date,
        now: Date,
        includesTime: Bool,
        mode: CountMode,
        repeatRule: RepeatRule,
        calendar: Calendar
    ) -> CountDirection {
        let past: CountDirection
        switch mode {
        case .countUp:
            past = .since
        case .countdown:
            past = .ago
        case .auto:
            past = repeatRule == .none ? .since : .ago
        }

        let comparison = includesTime ? anchor : calendar.startOfDay(for: anchor)
        let current = includesTime ? now : calendar.startOfDay(for: now)
        if current < comparison { return .left }
        if current == comparison { return .today }
        return past
    }

    private static func showsIntervalEnd(
        direction: CountDirection,
        reference: Date,
        now: Date,
        includesTime: Bool,
        calendar: Calendar
    ) -> (earlier: Date, later: Date) {
        let current = includesTime ? now : calendar.startOfDay(for: now)
        let target = includesTime ? reference : calendar.startOfDay(for: reference)
        switch direction {
        case .left:
            return (current, target)
        case .ago, .since:
            return (target, current)
        case .today:
            return (current, current)
        }
    }

    private static func breakdown(
        from earlier: Date,
        to later: Date,
        includesTime: Bool,
        calendar: Calendar
    ) -> (totalDays: Int, years: Int, months: Int, componentDays: Int, hours: Int, minutes: Int) {
        let start = calendar.startOfDay(for: earlier)
        let end = calendar.startOfDay(for: later)
        let totalDays = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: earlier, to: later)
        if includesTime {
            return (
                totalDays,
                parts.year ?? 0,
                parts.month ?? 0,
                parts.day ?? 0,
                parts.hour ?? 0,
                parts.minute ?? 0
            )
        }
        return (totalDays, parts.year ?? 0, parts.month ?? 0, parts.day ?? 0, 0, 0)
    }
}

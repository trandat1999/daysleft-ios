import Foundation

enum CountMagnitude: Equatable {
    case today
    case days
    case hours
    case minutes
}

/// User-facing count text. Every phrase that depends on a number is a plural
/// entry, so each language can use its own plural rules and word order.
/// Never build these by joining words in code.
///
/// Phrases with the number live in Localizable.xcstrings. Labels shown under
/// the big number leave the number out, which String Catalogs reject, so they
/// live in Units.stringsdict (one per language folder).
enum CountCopy {
    static func magnitude(_ result: DateMathResult) -> CountMagnitude {
        if result.direction == .today { return .today }
        if result.totalDays >= 1 { return .days }
        if result.hours >= 1 { return .hours }
        return .minutes
    }

    static func count(_ result: DateMathResult) -> Int {
        switch magnitude(result) {
        case .today: 0
        case .days: result.totalDays
        case .hours: result.hours
        case .minutes: result.minutes
        }
    }

    /// The big number, formatted for the user's locale.
    static func heroNumber(_ result: DateMathResult) -> String {
        count(result).formatted(.number)
    }

    /// The label shown under the big number, without the number ("days left").
    static func unitText(result: DateMathResult, category: EventCategory) -> String {
        let n = count(result)
        switch (magnitude(result), phraseKind(result.direction, category)) {
        case (.today, _): return String(localized: "today", bundle: .daysLeft)
        case (.days, .left): return String(localized: "unit.daysLeft", defaultValue: "\(n) days left", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.days, .ago): return String(localized: "unit.daysAgo", defaultValue: "\(n) days ago", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.days, .since): return String(localized: "unit.daysSince", defaultValue: "\(n) days since", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.days, .together): return String(localized: "unit.daysTogether", defaultValue: "\(n) days together", table: "Units", bundle: .daysLeft, comment: "Label under the big number for a couple's anniversary. Plural forms omit the number.")
        case (.hours, .left): return String(localized: "unit.hoursLeft", defaultValue: "\(n) hours left", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.hours, .ago): return String(localized: "unit.hoursAgo", defaultValue: "\(n) hours ago", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.hours, .since): return String(localized: "unit.hoursSince", defaultValue: "\(n) hours since", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.hours, .together): return String(localized: "unit.hoursTogether", defaultValue: "\(n) hours together", table: "Units", bundle: .daysLeft, comment: "Label under the big number for a couple's anniversary. Plural forms omit the number.")
        case (.minutes, .left): return String(localized: "unit.minutesLeft", defaultValue: "\(n) minutes left", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.minutes, .ago): return String(localized: "unit.minutesAgo", defaultValue: "\(n) minutes ago", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.minutes, .since): return String(localized: "unit.minutesSince", defaultValue: "\(n) minutes since", table: "Units", bundle: .daysLeft, comment: "Label under the big number. Plural forms omit the number.")
        case (.minutes, .together): return String(localized: "unit.minutesTogether", defaultValue: "\(n) minutes together", table: "Units", bundle: .daysLeft, comment: "Label under the big number for a couple's anniversary. Plural forms omit the number.")
        }
    }

    /// A short unit without direction ("days"), for tight widgets.
    static func shortUnit(result: DateMathResult) -> String {
        let n = count(result)
        switch magnitude(result) {
        case .today: return String(localized: "today", bundle: .daysLeft)
        case .days: return String(localized: "unit.days", defaultValue: "\(n) days", table: "Units", bundle: .daysLeft, comment: "Short label under the big number. Plural forms omit the number.")
        case .hours: return String(localized: "unit.hours", defaultValue: "\(n) hours", table: "Units", bundle: .daysLeft, comment: "Short label under the big number. Plural forms omit the number.")
        case .minutes: return String(localized: "unit.minutes", defaultValue: "\(n) minutes", table: "Units", bundle: .daysLeft, comment: "Short label under the big number. Plural forms omit the number.")
        }
    }

    /// The number and its label as one phrase ("5 days left").
    static func phrase(result: DateMathResult, category: EventCategory) -> String {
        let n = count(result)
        switch (magnitude(result), phraseKind(result.direction, category)) {
        case (.today, _): return String(localized: "Today", bundle: .daysLeft)
        case (.days, .left): return daysLeft(n)
        case (.days, .ago): return String(localized: "count.daysAgo", defaultValue: "\(n) days ago", bundle: .daysLeft)
        case (.days, .since): return String(localized: "count.daysSince", defaultValue: "\(n) days since", bundle: .daysLeft)
        case (.days, .together): return String(localized: "count.daysTogether", defaultValue: "\(n) days together", bundle: .daysLeft)
        case (.hours, .left): return hoursLeft(n)
        case (.hours, .ago): return String(localized: "count.hoursAgo", defaultValue: "\(n) hours ago", bundle: .daysLeft)
        case (.hours, .since): return String(localized: "count.hoursSince", defaultValue: "\(n) hours since", bundle: .daysLeft)
        case (.hours, .together): return String(localized: "count.hoursTogether", defaultValue: "\(n) hours together", bundle: .daysLeft)
        case (.minutes, .left): return String(localized: "count.minutesLeft", defaultValue: "\(n) minutes left", bundle: .daysLeft)
        case (.minutes, .ago): return String(localized: "count.minutesAgo", defaultValue: "\(n) minutes ago", bundle: .daysLeft)
        case (.minutes, .since): return String(localized: "count.minutesSince", defaultValue: "\(n) minutes since", bundle: .daysLeft)
        case (.minutes, .together): return String(localized: "count.minutesTogether", defaultValue: "\(n) minutes together", bundle: .daysLeft)
        }
    }

    /// The number and a short unit ("5 days"), for one-line widgets.
    static func shortPhrase(result: DateMathResult) -> String {
        let n = count(result)
        switch magnitude(result) {
        case .today: return String(localized: "Today", bundle: .daysLeft)
        case .days: return String(localized: "count.days", defaultValue: "\(n) days", bundle: .daysLeft)
        case .hours: return String(localized: "count.hours", defaultValue: "\(n) hours", bundle: .daysLeft)
        case .minutes: return String(localized: "count.minutes", defaultValue: "\(n) minutes", bundle: .daysLeft)
        }
    }

    static func daysLeft(_ n: Int) -> String {
        String(localized: "count.daysLeft", defaultValue: "\(n) days left", bundle: .daysLeft)
    }

    static func hoursLeft(_ n: Int) -> String {
        String(localized: "count.hoursLeft", defaultValue: "\(n) hours left", bundle: .daysLeft)
    }

    /// "1 year, 2 months, 5 days", localized by Foundation.
    static func breakdown(_ result: DateMathResult, locale: Locale = .current) -> String {
        guard result.years > 0 || result.months > 0 || result.componentDays > 0 else { return "" }
        var parts = DateComponents()
        parts.year = result.years
        parts.month = result.months
        parts.day = result.componentDays
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.year, .month, .day]
        formatter.zeroFormattingBehavior = .dropAll
        var calendar = Calendar.current
        calendar.locale = locale
        formatter.calendar = calendar
        return formatter.string(from: parts) ?? ""
    }

    static func accessibility(snapshot: EventSnapshot, result: DateMathResult) -> String {
        let name = snapshot.title.isEmpty ? String(localized: "Event", bundle: .daysLeft) : snapshot.title
        if result.showsLiveTimer {
            return String(localized: "a11y.countingDown", defaultValue: "\(name), counting down", bundle: .daysLeft)
        }
        let value = phrase(result: result, category: snapshot.category)
        return String(localized: "a11y.count", defaultValue: "\(name), \(value)", bundle: .daysLeft, comment: "VoiceOver label: event name, then the count phrase.")
    }

    private enum PhraseKind {
        case left, ago, since, together
    }

    private static func phraseKind(_ direction: CountDirection, _ category: EventCategory) -> PhraseKind {
        switch direction {
        case .left, .today: .left
        case .ago: .ago
        case .since: category == .love ? .together : .since
        }
    }
}

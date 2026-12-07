import Foundation

enum CountMagnitude: Equatable {
    case today
    case days
    case hours
    case minutes
}

enum CountCopy {
    static func magnitude(_ result: DateMathResult) -> CountMagnitude {
        if result.direction == .today { return .today }
        if result.totalDays >= 1 { return .days }
        if result.hours >= 1 { return .hours }
        return .minutes
    }

    static func heroNumber(_ result: DateMathResult) -> String {
        switch magnitude(result) {
        case .today:
            return "0"
        case .days:
            return String(result.totalDays)
        case .hours:
            return String(result.hours)
        case .minutes:
            return String(result.minutes)
        }
    }

    static func unitText(result: DateMathResult, category: EventCategory) -> String {
        switch magnitude(result) {
        case .today:
            return String(localized: "today")
        case .days:
            return dayUnit(count: result.totalDays, direction: result.direction, category: category)
        case .hours:
            return hourUnit(count: result.hours, direction: result.direction, category: category)
        case .minutes:
            return minuteUnit(count: result.minutes, direction: result.direction, category: category)
        }
    }

    static func shortUnit(result: DateMathResult) -> String {
        switch magnitude(result) {
        case .today:
            return String(localized: "today")
        case .days:
            return result.totalDays == 1 ? String(localized: "day") : String(localized: "days")
        case .hours:
            return result.hours == 1 ? String(localized: "hour") : String(localized: "hours")
        case .minutes:
            return result.minutes == 1 ? String(localized: "minute") : String(localized: "minutes")
        }
    }

    static func breakdown(_ result: DateMathResult) -> String {
        var parts: [String] = []
        if result.years > 0 {
            parts.append(quantity(result.years, one: String(localized: "year"), other: String(localized: "years")))
        }
        if result.months > 0 {
            parts.append(quantity(result.months, one: String(localized: "month"), other: String(localized: "months")))
        }
        if result.componentDays > 0 {
            parts.append(quantity(result.componentDays, one: String(localized: "day"), other: String(localized: "days")))
        }
        if parts.isEmpty, result.weeks > 0 {
            parts.append(quantity(result.weeks, one: String(localized: "week"), other: String(localized: "weeks")))
        }
        return parts.joined(separator: " · ")
    }

    private static func quantity(_ count: Int, one: String, other: String) -> String {
        "\(count) \(count == 1 ? one : other)"
    }

    static func accessibility(snapshot: EventSnapshot, result: DateMathResult) -> String {
        let name = snapshot.title.isEmpty ? String(localized: "Event") : snapshot.title
        if result.showsLiveTimer {
            return "\(name), \(String(localized: "counting down"))"
        }
        return "\(name), \(heroNumber(result)) \(unitText(result: result, category: snapshot.category))"
    }

    private static func dayUnit(count: Int, direction: CountDirection, category: EventCategory) -> String {
        let singular = count == 1
        switch direction {
        case .left, .today:
            return singular ? String(localized: "day left") : String(localized: "days left")
        case .ago:
            return singular ? String(localized: "day ago") : String(localized: "days ago")
        case .since:
            if category == .love {
                return singular ? String(localized: "day together") : String(localized: "days together")
            }
            return singular ? String(localized: "day since") : String(localized: "days since")
        }
    }

    private static func hourUnit(count: Int, direction: CountDirection, category: EventCategory) -> String {
        let singular = count == 1
        switch direction {
        case .left, .today:
            return singular ? String(localized: "hour left") : String(localized: "hours left")
        case .ago:
            return singular ? String(localized: "hour ago") : String(localized: "hours ago")
        case .since:
            if category == .love {
                return singular ? String(localized: "hour together") : String(localized: "hours together")
            }
            return singular ? String(localized: "hour since") : String(localized: "hours since")
        }
    }

    private static func minuteUnit(count: Int, direction: CountDirection, category: EventCategory) -> String {
        let singular = count == 1
        switch direction {
        case .left, .today:
            return singular ? String(localized: "minute left") : String(localized: "minutes left")
        case .ago:
            return singular ? String(localized: "minute ago") : String(localized: "minutes ago")
        case .since:
            if category == .love {
                return singular ? String(localized: "minute together") : String(localized: "minutes together")
            }
            return singular ? String(localized: "minute since") : String(localized: "minutes since")
        }
    }
}

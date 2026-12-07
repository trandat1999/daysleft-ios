import Foundation

enum TestCalendars {
    static func newYork() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    static func utc() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    static func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 0,
        _ minute: Int = 0,
        calendar: Calendar
    ) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components)!
    }
}

func testSnapshot(
    title: String = "Event",
    target: Date,
    includesTime: Bool = false,
    mode: CountMode = .countdown,
    repeatRule: RepeatRule = .none,
    pinned: Bool = false,
    offsets: [Int] = [0],
    category: EventCategory = .personal
) -> EventSnapshot {
    EventSnapshot(
        id: UUID(),
        title: title,
        targetDate: target,
        includesTime: includesTime,
        mode: mode,
        category: category,
        repeatRule: repeatRule,
        notifyOffsets: offsets,
        isPinned: pinned,
        createdAt: target
    )
}

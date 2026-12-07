import Foundation

struct NotificationPlan: Equatable, Sendable {
    var identifier: String
    var fireDate: Date
    var title: String
    var body: String
}

enum NotificationPlanner {
    /// Builds the nearest notifications, capped at iOS's pending limit of 64.
    /// Repeating events are scheduled for the next occurrence only.
    static func plans(
        for events: [EventSnapshot],
        now: Date,
        calendar: Calendar,
        limit: Int = 64
    ) -> [NotificationPlan] {
        var plans: [NotificationPlan] = []
        for event in events {
            let occurrence = NextOccurrence.date(
                original: event.targetDate,
                rule: event.repeatRule,
                includesTime: event.includesTime,
                now: now,
                calendar: calendar
            )
            let offsets = Set(event.notifyOffsets.filter { $0 >= 0 })
            for offset in offsets {
                guard let fireDate = fireDate(
                    occurrence: occurrence,
                    offset: offset,
                    includesTime: event.includesTime,
                    calendar: calendar
                ), fireDate > now else { continue }
                plans.append(
                    NotificationPlan(
                        identifier: "\(event.id.uuidString)#\(offset)",
                        fireDate: fireDate,
                        title: title(for: event),
                        body: message(category: event.category, offset: offset, title: event.title)
                    )
                )
            }
        }
        return Array(plans.sorted { $0.fireDate < $1.fireDate }.prefix(max(limit, 0)))
    }

    static func fireDate(
        occurrence: Date,
        offset: Int,
        includesTime: Bool,
        calendar: Calendar
    ) -> Date? {
        guard let shifted = calendar.date(byAdding: .day, value: -offset, to: occurrence) else { return nil }
        if includesTime { return shifted }
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: shifted)
    }

    private static func title(for event: EventSnapshot) -> String {
        if let emoji = event.emoji, !emoji.isEmpty {
            return "\(emoji) \(event.title)"
        }
        return event.title
    }

    static func message(category: EventCategory, offset: Int, title: String) -> String {
        let lead: String
        switch category {
        case .love: lead = String(localized: "A day for the two of you")
        case .family: lead = String(localized: "A family moment")
        case .school: lead = String(localized: "Time to focus")
        case .travel: lead = String(localized: "Time to head out")
        case .holiday: lead = String(localized: "A holiday is near")
        case .personal: lead = String(localized: "A day you marked")
        case .other: lead = String(localized: "Coming up")
        }
        switch offset {
        case 0:
            return "\(String(localized: "Today")). \(lead): \(title)."
        case 1:
            return "\(String(localized: "Tomorrow")). \(lead): \(title)."
        default:
            let days = offset == 1 ? String(localized: "day") : String(localized: "days")
            return "\(String(localized: "In")) \(offset) \(days). \(lead): \(title)."
        }
    }
}

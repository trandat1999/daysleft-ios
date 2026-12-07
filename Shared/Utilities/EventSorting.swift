import Foundation

enum EventSorting {
    static func nearestFirst(
        _ events: [EventSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [EventSnapshot] {
        events.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned && !rhs.isPinned
            }
            let left = DateMath.evaluate(snapshot: lhs, now: now, calendar: calendar)
            let right = DateMath.evaluate(snapshot: rhs, now: now, calendar: calendar)
            if left.totalDays != right.totalDays {
                return left.totalDays < right.totalDays
            }
            let titleOrder = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
            if titleOrder != .orderedSame {
                return titleOrder == .orderedAscending
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }
}

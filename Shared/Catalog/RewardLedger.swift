import Foundation

struct RewardLedger: Codable, Equatable, Sendable {
    var templates: [String: Date]
    var packs: [String: Date]
    var largeWidgetUntil: Date?
    var extraEventSlotUntil: Date?
    var shareExportUntil: Date?

    static let empty = RewardLedger(
        templates: [:],
        packs: [:],
        largeWidgetUntil: nil,
        extraEventSlotUntil: nil,
        shareExportUntil: nil
    )

    func templateExpiry(id: String, now: Date) -> Date? {
        active(templates[id], now: now)
    }

    func packExpiry(id: String, now: Date) -> Date? {
        active(packs[id], now: now)
    }

    func largeWidgetActive(now: Date) -> Bool {
        active(largeWidgetUntil, now: now) != nil
    }

    func extraSlotActive(now: Date) -> Bool {
        active(extraEventSlotUntil, now: now) != nil
    }

    func shareExportActive(now: Date) -> Bool {
        active(shareExportUntil, now: now) != nil
    }

    mutating func grantTemplate(id: String, days: Int, now: Date) {
        templates[id] = extend(templates[id], days: days, now: now)
    }

    mutating func grantPack(id: String, days: Int, now: Date) {
        packs[id] = extend(packs[id], days: days, now: now)
    }

    mutating func grantLargeWidget(days: Int, now: Date) {
        largeWidgetUntil = extend(largeWidgetUntil, days: days, now: now)
    }

    mutating func grantExtraSlot(days: Int, now: Date) {
        extraEventSlotUntil = extend(extraEventSlotUntil, days: days, now: now)
    }

    mutating func grantShareExport(days: Int, now: Date) {
        shareExportUntil = extend(shareExportUntil, days: days, now: now)
    }

    private func active(_ date: Date?, now: Date) -> Date? {
        guard let date, date > now else { return nil }
        return date
    }

    private func extend(_ existing: Date?, days: Int, now: Date) -> Date {
        let clamped = min(max(days, 1), 90)
        let start = max(now, existing ?? now)
        return start.addingTimeInterval(TimeInterval(clamped) * 86_400)
    }
}

enum RewardTimeLeft {
    static func label(until date: Date, now: Date) -> String {
        let seconds = date.timeIntervalSince(now)
        if seconds <= 0 { return String(localized: "Expired") }
        let hours = Int(ceil(seconds / 3600))
        if hours < 48 {
            if hours <= 1 { return String(localized: "1 hour left") }
            return String(format: String(localized: "%lld hours left"), hours)
        }
        let days = Int(ceil(seconds / 86_400))
        if days == 1 { return String(localized: "1 day left") }
        return String(format: String(localized: "%lld days left"), days)
    }
}

import Foundation

struct AdImpressionLog: Codable, Equatable, Sendable {
    var sessionCount: Int
    var dayStamp: String
    var dayCount: Int
    var lastShown: Date?

    static let empty = AdImpressionLog(sessionCount: 0, dayStamp: "", dayCount: 0, lastShown: nil)

    func normalized(now: Date, calendar: Calendar) -> AdImpressionLog {
        let stamp = AdFrequency.dayStamp(now, calendar: calendar)
        guard stamp == dayStamp else {
            return AdImpressionLog(sessionCount: sessionCount, dayStamp: stamp, dayCount: 0, lastShown: lastShown)
        }
        return self
    }
}

enum AdFrequency {
    static func allows(
        placement: AdPlacement,
        log: AdImpressionLog,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard placement.enabled else { return false }
        if let cap = placement.capPerSession, log.sessionCount >= cap { return false }
        let stamp = dayStamp(now, calendar: calendar)
        let shownToday = log.dayStamp == stamp ? log.dayCount : 0
        if let cap = placement.capPerDay, shownToday >= cap { return false }
        if placement.minIntervalSeconds > 0, let last = log.lastShown {
            if now.timeIntervalSince(last) < Double(placement.minIntervalSeconds) {
                return false
            }
        }
        return true
    }

    static func record(
        log: AdImpressionLog,
        now: Date,
        calendar: Calendar
    ) -> AdImpressionLog {
        let stamp = dayStamp(now, calendar: calendar)
        let shownToday = log.dayStamp == stamp ? log.dayCount : 0
        return AdImpressionLog(
            sessionCount: log.sessionCount + 1,
            dayStamp: stamp,
            dayCount: shownToday + 1,
            lastShown: now
        )
    }

    static func dayStamp(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// Keeps full-screen ads away from new users: the first ones decide whether the app stays installed.
enum InterstitialGrace {
    /// Days since the first launch before any interstitial.
    static let minimumDays = 2
    /// Saved events (including the one just saved) before any interstitial.
    static let minimumSaves = 3

    static func allows(firstLaunch: Date, saves: Int, now: Date, calendar: Calendar) -> Bool {
        guard saves >= minimumSaves else { return false }
        let start = calendar.startOfDay(for: firstLaunch)
        let today = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        return days >= minimumDays
    }
}

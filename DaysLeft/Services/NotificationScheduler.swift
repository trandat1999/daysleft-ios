import Foundation
import UserNotifications

enum NotificationScheduler {
    /// Replaces this app's pending event reminders. Skips scheduling when the
    /// user has not granted notification permission.
    @discardableResult
    static func reschedule(
        events: [EventSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) async -> Int {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
            || settings.authorizationStatus == .ephemeral
        else {
            center.removeAllPendingNotificationRequests()
            return 0
        }

        let plans = NotificationPlanner.plans(for: events, now: now, calendar: calendar)
        center.removeAllPendingNotificationRequests()
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default
            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: plan.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: plan.identifier,
                content: content,
                trigger: trigger
            )
            do {
                try await center.add(request)
            } catch {
                // Keep going so one bad request does not block the rest.
                continue
            }
        }
        return plans.count
    }

    #if DEBUG
    /// One-shot reminder used to verify permission + banners on simulator.
    static func scheduleDebugPing(after seconds: TimeInterval = 60) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
        else {
            return false
        }

        let content = UNMutableNotificationContent()
        content.title = "DaysLeft"
        content.body = String(localized: "Debug reminder — notifications are working.")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(seconds, 1),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "daysleft.debug.ping",
            content: content,
            trigger: trigger
        )
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }
    #endif
}

import UserNotifications

/// Shows banners while DaysLeft is in the foreground, and keeps the system
/// notification list in sync. Without this, local reminders look "broken"
/// during in-app testing because iOS suppresses them by default.
final class NotificationCenterDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationCenterDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound, .badge]
    }
}

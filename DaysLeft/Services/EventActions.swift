import SwiftData
import WidgetKit

@MainActor
enum EventActions {
    @discardableResult
    static func commit(_ context: ModelContext, notifyAds: Bool = false) -> Bool {
        do {
            try context.save()
        } catch {
            return false
        }
        let events = (try? context.fetch(FetchDescriptor<Event>())) ?? []
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            await NotificationScheduler.reschedule(events: events.map(EventSnapshot.init))
        }
        if notifyAds {
            AdCenter.shared.noteEventSaved()
        }
        return true
    }

    /// Call on launch / when returning to the foreground so reminders stay
    /// aligned after permission changes without needing to re-edit an event.
    static func refreshReminders(_ context: ModelContext) {
        let events = (try? context.fetch(FetchDescriptor<Event>())) ?? []
        Task {
            await NotificationScheduler.reschedule(events: events.map(EventSnapshot.init))
        }
    }
}

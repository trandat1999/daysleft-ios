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
        NotificationScheduler.reschedule(events: events.map(EventSnapshot.init))
        WidgetCenter.shared.reloadAllTimelines()
        if notifyAds {
            AdCenter.shared.noteEventSaved()
        }
        return true
    }
}

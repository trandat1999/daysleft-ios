import Foundation
import SwiftData

enum WidgetEventLoader {
    static func snapshots() -> [EventSnapshot] {
        let context = ModelContext(Persistence.shared)
        let events = (try? context.fetch(FetchDescriptor<Event>())) ?? []
        return EventSorting.nearestFirst(events.map(EventSnapshot.init))
    }
}

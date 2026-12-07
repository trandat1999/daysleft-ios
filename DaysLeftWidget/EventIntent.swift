import AppIntents
import Foundation

struct EventEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Event")
    static var defaultQuery = EventEntityQuery()

    var id: String
    var title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: LocalizedStringResource(stringLiteral: title))
    }
}

struct EventEntityQuery: EntityQuery, EntityStringQuery {
    func entities(for identifiers: [EventEntity.ID]) async throws -> [EventEntity] {
        mapped().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [EventEntity] {
        mapped()
    }

    func entities(matching string: String) async throws -> [EventEntity] {
        mapped().filter { $0.title.localizedCaseInsensitiveContains(string) }
    }

    func defaultResult() async -> EventEntity? {
        mapped().first
    }

    private func mapped() -> [EventEntity] {
        WidgetEventLoader.snapshots().map { snapshot in
            let prefix = snapshot.emoji.map { "\($0) " } ?? ""
            return EventEntity(id: snapshot.id.uuidString, title: prefix + snapshot.title)
        }
    }
}

struct SelectEventIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Event"
    static var description = IntentDescription("Choose which event this widget shows.")

    @Parameter(title: "Event")
    var event: EventEntity?
}

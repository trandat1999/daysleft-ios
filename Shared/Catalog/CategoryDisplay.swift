import Foundation

enum CategoryDisplay {
    static func title(id: String, catalog: CatalogSnapshot) -> String {
        if let match = catalog.categories.first(where: { $0.id == id }) {
            return match.name
        }
        if let known = EventCategory(rawValue: id) {
            return known.title
        }
        return id
    }

    static func symbol(id: String) -> String {
        EventCategory(rawValue: id)?.symbolName ?? "circle"
    }

    static func stored(slug: String) -> (EventCategory, String) {
        if let known = EventCategory(rawValue: slug) {
            return (known, slug)
        }
        return (.other, slug)
    }
}

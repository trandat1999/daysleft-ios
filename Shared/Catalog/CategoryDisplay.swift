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

    static func symbol(for category: CatalogCategory) -> String {
        if let symbol = category.sfSymbol, !symbol.isEmpty {
            return symbol
        }
        return symbol(id: category.id)
    }

    static func title(for category: CatalogCategory) -> String {
        if let emoji = category.emoji, !emoji.isEmpty {
            return "\(emoji)  \(category.name)"
        }
        return category.name
    }

    static func presetTitle(_ preset: CatalogPreset) -> String {
        if let emoji = preset.emoji, !emoji.isEmpty {
            return "\(emoji)  \(preset.title)"
        }
        return preset.title
    }

    static func stored(slug: String) -> (EventCategory, String) {
        if let known = EventCategory(rawValue: slug) {
            return (known, slug)
        }
        return (.other, slug)
    }
}

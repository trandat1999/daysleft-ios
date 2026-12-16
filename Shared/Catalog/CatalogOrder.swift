import Foundation

enum CatalogOrder {
    static func templates(_ items: [CatalogTemplate]) -> [CatalogTemplate] {
        items.sorted(by: template)
    }

    static func collections(_ items: [CatalogCollection]) -> [CatalogCollection] {
        items.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    static func categories(_ items: [CatalogCategory]) -> [CatalogCategory] {
        items.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    static func presets(_ items: [CatalogPreset]) -> [CatalogPreset] {
        items.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    static func template(_ lhs: CatalogTemplate, _ rhs: CatalogTemplate) -> Bool {
        if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }
}

enum PresetTheme {
    /// Uses `defaultTemplateId` when that slug is in the catalog and `canUse` allows it.
    /// Unknown or locked slugs fall back, so a new event never starts on a theme the user cannot use.
    static func id(
        preset: CatalogPreset,
        catalog: CatalogSnapshot,
        fallback: String,
        canUse: (CatalogTemplate) -> Bool = { _ in true }
    ) -> String {
        if let suggested = preset.defaultTemplateId, let template = catalog.template(id: suggested), canUse(template) {
            return suggested
        }
        return fallback
    }
}

enum CatalogAction: Equatable {
    case web(URL)
    case deepLink(URL)

    /// `https` opens in the browser. `daysleft` stays inside the app. Anything else is ignored.
    static func parse(_ raw: String?) -> CatalogAction? {
        guard let raw, !raw.isEmpty, let url = URL(string: raw), let scheme = url.scheme?.lowercased() else {
            return nil
        }
        switch scheme {
        case "https":
            return .web(url)
        case "daysleft":
            return .deepLink(url)
        default:
            return nil
        }
    }
}

enum DaysLeftLink: Equatable {
    case paywall
    case newEvent
    case largeWidgetReward
    case event(UUID)
    case theme(String)

    static func parse(_ url: URL) -> DaysLeftLink? {
        guard url.scheme?.lowercased() == "daysleft" else { return nil }
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        switch url.host?.lowercased() {
        case "paywall":
            return .paywall
        case "new":
            return .newEvent
        case "reward":
            return path == "large-widget" ? .largeWidgetReward : nil
        case "event":
            guard let id = UUID(uuidString: path) else { return nil }
            return .event(id)
        case "templates":
            guard !path.isEmpty else { return nil }
            return .theme(path)
        default:
            return nil
        }
    }
}

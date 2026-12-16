import Foundation

/// Picks server text in the language the app is running in.
///
/// The catalog sends English in the plain field (`name`) and, when an editor translated it, a map such as
/// `nameLocalized: {"en": "Birthday", "vi": "Sinh nhật"}`. The map is kept on disk with every language, so
/// changing the phone's language needs no new download.
enum ContentLanguage {
    /// The app's own UI language first, so server text never mixes with a different UI language.
    static var preferred: [String] { Bundle.main.preferredLocalizations }

    static func pick(_ map: [String: String]?, fallback: String, preferred: [String] = preferred) -> String {
        pickValue(map, fallback: fallback, preferred: preferred)
    }

    static func pick(_ map: [String: String]?, fallback: String?, preferred: [String] = preferred) -> String? {
        guard let map, !map.isEmpty else { return fallback }
        return pickValue(map, fallback: fallback ?? "", preferred: preferred).nilIfEmpty ?? fallback
    }

    static func pick(_ map: [String: [String]]?, fallback: [String]?, preferred: [String] = preferred) -> [String]? {
        guard let map, !map.isEmpty else { return fallback }
        let picked = pickValue(map, fallback: fallback ?? [], preferred: preferred)
        return picked.isEmpty ? fallback : picked
    }

    /// Exact code first ("pt-BR"), then the same base language ("pt" matches "pt-BR"), then English.
    static func pickValue<Value>(_ map: [String: Value]?, fallback: Value, preferred: [String]) -> Value {
        guard let map, !map.isEmpty else { return fallback }
        for code in preferred {
            if let match = map.first(where: { $0.key.caseInsensitiveCompare(code) == .orderedSame }) {
                return match.value
            }
            let base = baseLanguage(code)
            if let match = map.keys.sorted().first(where: { baseLanguage($0) == base }), let value = map[match] {
                return value
            }
        }
        return map["en"] ?? fallback
    }

    private static func baseLanguage(_ code: String) -> String {
        code.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { $0.lowercased() } ?? code.lowercased()
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

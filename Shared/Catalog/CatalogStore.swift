import Foundation

enum CatalogBundleToken {
    private final class Marker: NSObject {}

    static var bundle: Bundle { Bundle(for: Marker.self) }
}

enum BundledCatalog {
    private static let resourceName = "catalog-fallback"

    static func snapshot() -> CatalogSnapshot {
        if let url = CatalogBundleToken.bundle.url(forResource: resourceName, withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let response = try? APIDates.makeDecoder().decode(CatalogResponse.self, from: data) {
            return CatalogMerge.sanitize(CatalogMerge.snapshot(from: response))
        }
        return emergency
    }

    private static let emergency = CatalogSnapshot(
        catalogVersion: 1,
        serverTime: Date(timeIntervalSince1970: 0),
        templates: [
            CatalogTemplate(
                id: "minimal-light",
                name: "Minimal Light",
                description: nil,
                tags: [],
                collectionId: "essentials",
                access: TemplateAccess(tier: .free),
                platforms: ["ios"],
                minAppVersion: MinAppVersion(ios: "1.0.0", android: "1.0.0"),
                revision: 1,
                updatedAt: nil,
                definition: .fallback
            )
        ],
        collections: [
            CatalogCollection(id: "essentials", name: "Essentials", description: nil, sortOrder: 10, updatedAt: nil)
        ],
        campaigns: [],
        packs: [],
        presets: [],
        categories: []
    )
}

/// In-memory view of the App Group cache. The widget reads this and never hits the network.
final class CatalogStore: @unchecked Sendable {
    static let shared = CatalogStore()

    private let lock = NSLock()
    private var catalogCache: CatalogSnapshot?
    private var configCache: RemoteConfigSnapshot?

    func catalog() -> CatalogSnapshot {
        lock.lock()
        defer { lock.unlock() }
        if let catalogCache { return catalogCache }
        let loaded = CatalogMerge.sanitize(CatalogDisk.loadCatalog())
        catalogCache = loaded
        return loaded
    }

    func config() -> RemoteConfigSnapshot {
        lock.lock()
        defer { lock.unlock() }
        if let configCache { return configCache }
        let loaded = CatalogDisk.loadConfig()
        configCache = loaded
        return loaded
    }

    func ledger() -> RewardLedger {
        CatalogDisk.loadLedger()
    }

    func save(catalog: CatalogSnapshot, meta: SyncMeta) {
        CatalogDisk.save(catalog: catalog, meta: meta)
        lock.lock()
        catalogCache = catalog
        lock.unlock()
    }

    func save(config: RemoteConfigSnapshot, meta: SyncMeta) {
        CatalogDisk.save(config: config, meta: meta)
        lock.lock()
        configCache = config
        lock.unlock()
    }

    func saveLedger(_ ledger: RewardLedger) {
        CatalogDisk.saveLedger(ledger)
    }

    func resolvedTheme(id: String, isPro: Bool, now: Date = .now, appVersion: String = AppVersion.current) -> Theme {
        let decision = AccessPolicy.resolve(
            themeID: id,
            catalog: catalog(),
            isPro: isPro,
            ledger: ledger(),
            now: now,
            appVersion: appVersion
        )
        return Theme(template: decision.template)
    }

    func decision(id: String, isPro: Bool, now: Date = .now, appVersion: String = AppVersion.current) -> AccessDecision {
        AccessPolicy.resolve(
            themeID: id,
            catalog: catalog(),
            isPro: isPro,
            ledger: ledger(),
            now: now,
            appVersion: appVersion
        )
    }
}

enum AppVersion {
    static var current: String {
        let bundle = Bundle.main
        return bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }
}

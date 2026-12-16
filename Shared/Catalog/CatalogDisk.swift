import Foundation

enum CatalogDisk {
    private static let folderName = "Catalog"
    private static let catalogFile = "catalog.json"
    private static let configFile = "config.json"
    private static let metaFile = "sync-meta.json"
    private static let ledgerKey = "rewardLedger"
    private static let impressionsKey = "adImpressions"
    private static let dismissedKey = "dismissedAnnouncementIDs"
    private static let softUpdateKey = "dismissedSoftUpdateVersion"
    private static let firstLaunchKey = "adsFirstLaunch"
    private static let savesKey = "adsSavedEventCount"

    static var defaults: UserDefaults { EntitlementStore.suite }

    static func loadCatalog() -> CatalogSnapshot {
        if let stored: CatalogSnapshot = read(catalogFile) {
            return stored
        }
        return BundledCatalog.snapshot()
    }

    static func loadConfig() -> RemoteConfigSnapshot {
        read(configFile) ?? .bundled
    }

    static func loadMeta() -> SyncMeta {
        read(metaFile) ?? .empty
    }

    static func save(catalog: CatalogSnapshot, meta: SyncMeta) {
        write(catalog, catalogFile)
        write(meta, metaFile)
    }

    static func save(config: RemoteConfigSnapshot, meta: SyncMeta) {
        write(config, configFile)
        write(meta, metaFile)
    }

    /// The first time ads were set up on this install; recorded on first read.
    static func firstLaunch(now: Date = .now) -> Date {
        if let stored = defaults.object(forKey: firstLaunchKey) as? Date { return stored }
        defaults.set(now, forKey: firstLaunchKey)
        return now
    }

    /// Counts saved events for the interstitial grace period and returns the new total.
    static func recordSave() -> Int {
        let next = defaults.integer(forKey: savesKey) + 1
        defaults.set(next, forKey: savesKey)
        return next
    }

    static func loadLedger() -> RewardLedger {
        guard let data = defaults.data(forKey: ledgerKey),
              let ledger = try? APIDates.makeDecoder().decode(RewardLedger.self, from: data) else {
            return .empty
        }
        return ledger
    }

    static func saveLedger(_ ledger: RewardLedger) {
        if let data = try? APIDates.makeEncoder().encode(ledger) {
            defaults.set(data, forKey: ledgerKey)
        }
    }

    static func loadImpressions() -> [String: AdImpressionLog] {
        guard let data = defaults.data(forKey: impressionsKey),
              let log = try? APIDates.makeDecoder().decode([String: AdImpressionLog].self, from: data) else {
            return [:]
        }
        return log
    }

    static func saveImpressions(_ log: [String: AdImpressionLog]) {
        if let data = try? APIDates.makeEncoder().encode(log) {
            defaults.set(data, forKey: impressionsKey)
        }
    }

    static func dismissedAnnouncementIDs() -> Set<String> {
        Set(defaults.stringArray(forKey: dismissedKey) ?? [])
    }

    static func dismissAnnouncement(_ id: String) {
        var ids = dismissedAnnouncementIDs()
        ids.insert(id)
        defaults.set(Array(ids), forKey: dismissedKey)
    }

    static func dismissedSoftUpdate() -> String? {
        defaults.string(forKey: softUpdateKey)
    }

    static func dismissSoftUpdate(_ version: String) {
        defaults.set(version, forKey: softUpdateKey)
    }

    static func supportDirectory() -> URL {
        let base: URL
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id) {
            base = group.appendingPathComponent("Library/Application Support", isDirectory: true)
        } else {
            base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        }
        let folder = base.appendingPathComponent(folderName, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private static func read<T: Decodable>(_ name: String) -> T? {
        let url = supportDirectory().appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? APIDates.makeDecoder().decode(T.self, from: data)
    }

    private static func write<T: Encodable>(_ value: T, _ name: String) {
        let url = supportDirectory().appendingPathComponent(name)
        guard let data = try? APIDates.makeEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

enum RemoteImageStore {
    static func fileURL(for remoteURL: String) -> URL? {
        guard !remoteURL.isEmpty else { return nil }
        let name = stableName(remoteURL)
        let url = directory().appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    static func data(for remoteURL: String) -> Data? {
        guard let url = fileURL(for: remoteURL) else { return nil }
        return try? Data(contentsOf: url)
    }

    static func store(_ data: Data, for remoteURL: String) {
        let url = directory().appendingPathComponent(stableName(remoteURL))
        try? data.write(to: url, options: .atomic)
    }

    static func directory() -> URL {
        let base: URL
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id) {
            base = group.appendingPathComponent("Library/Caches/template-images", isDirectory: true)
        } else {
            base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("template-images", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    private static func stableName(_ remoteURL: String) -> String {
        var hash: UInt64 = 1469598103934665603
        for byte in remoteURL.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return String(hash, radix: 16) + ".jpg"
    }
}

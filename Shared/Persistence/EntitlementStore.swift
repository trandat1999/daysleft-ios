import Foundation

/// Pro status cached in the App Group so the widget can read it without a network call.
enum EntitlementStore {
    private static let proKey = "isPro"
    private static let debugKey = "debugForcePro"
    private static let syncKey = "iCloudSyncRequested"

    static let suite: UserDefaults = UserDefaults(suiteName: AppGroup.id) ?? .standard

    static var storedPro: Bool {
        get { suite.bool(forKey: proKey) }
        set { suite.set(newValue, forKey: proKey) }
    }

    static var debugForcePro: Bool {
        get { suite.bool(forKey: debugKey) }
        set { suite.set(newValue, forKey: debugKey) }
    }

    static var iCloudSyncRequested: Bool {
        get { suite.bool(forKey: syncKey) }
        set { suite.set(newValue, forKey: syncKey) }
    }

    static var isPro: Bool {
        #if DEBUG
        if debugForcePro { return true }
        #endif
        return storedPro
    }
}

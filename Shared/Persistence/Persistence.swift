import Foundation
import SwiftData

/// What the app actually did with iCloud sync at launch.
enum SyncState: Equatable {
    /// The user has not asked for sync, or this process never syncs (the widget).
    case off
    /// Sync was asked for but Pro is not active, so the store stays on this device.
    case needsPro
    /// Sync was asked for but no iCloud account is signed in on this device.
    case noAccount
    /// Sync was asked for but the CloudKit store could not open.
    case failed
    /// Events sync through the private iCloud container.
    case active
}

enum Persistence {
    static let storeName = "DaysLeft"
    static let cloudKitContainerID = "iCloud.com.datnuclear.daysleft"

    static let shared: ModelContainer = makeDiskContainer()

    /// Set when `shared` is created. Read it after the container exists.
    private(set) static var syncState: SyncState = .off

    static func makePreviewContainer() -> ModelContainer {
        let schema = Schema([Event.self])
        let configuration = ModelConfiguration(
            "DaysLeftPreview",
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create the preview store: \(error)")
        }
    }

    /// Whether launch should try the CloudKit store, and if not, why.
    /// Returns nil when CloudKit should be attempted.
    static func syncBlocker(requested: Bool, isPro: Bool, hasICloudAccount: Bool) -> SyncState? {
        guard requested else { return .off }
        guard isPro else { return .needsPro }
        guard hasICloudAccount else { return .noAccount }
        return nil
    }

    /// CloudKit is attempted only in the app, after the user turns sync on.
    /// A failure falls back to the local App Group store so the app can still
    /// launch, and `syncState` records why sync is not running.
    private static func makeDiskContainer() -> ModelContainer {
        let schema = Schema([Event.self])
        var attempts: [ModelConfiguration] = []

        #if WIDGET_EXTENSION
        let blocker: SyncState? = .off
        #else
        let blocker = syncBlocker(
            requested: EntitlementStore.iCloudSyncRequested,
            isPro: EntitlementStore.isPro,
            hasICloudAccount: FileManager.default.ubiquityIdentityToken != nil
        )
        #endif

        if blocker == nil {
            attempts.append(
                ModelConfiguration(
                    storeName,
                    schema: schema,
                    groupContainer: .identifier(AppGroup.id),
                    cloudKitDatabase: .private(cloudKitContainerID)
                )
            )
        }
        attempts.append(
            ModelConfiguration(
                storeName,
                schema: schema,
                groupContainer: .identifier(AppGroup.id),
                cloudKitDatabase: .none
            )
        )
        attempts.append(
            ModelConfiguration(
                storeName,
                schema: schema,
                groupContainer: .none,
                cloudKitDatabase: .none
            )
        )

        for (index, configuration) in attempts.enumerated() {
            if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
                if let blocker {
                    syncState = blocker
                } else {
                    syncState = index == 0 ? .active : .failed
                }
                return container
            }
        }
        fatalError("Unable to create the DaysLeft store.")
    }
}

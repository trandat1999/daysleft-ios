import Foundation
import SwiftData

enum Persistence {
    static let storeName = "DaysLeft"

    static let shared: ModelContainer = makeDiskContainer()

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

    /// CloudKit is attempted only after the user turns sync on. A failure falls
    /// back to the local App Group store so the app can still launch.
    private static func makeDiskContainer() -> ModelContainer {
        let schema = Schema([Event.self])
        var attempts: [ModelConfiguration] = []
        if EntitlementStore.isPro && EntitlementStore.iCloudSyncRequested {
            attempts.append(
                ModelConfiguration(
                    storeName,
                    schema: schema,
                    groupContainer: .identifier(AppGroup.id),
                    cloudKitDatabase: .automatic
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

        for configuration in attempts {
            if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
                return container
            }
        }
        fatalError("Unable to create the DaysLeft store.")
    }
}

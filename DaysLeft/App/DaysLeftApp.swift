import SwiftData
import SwiftUI

@main
struct DaysLeftApp: App {
    @State private var purchases = PurchaseManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(purchases)
                .task { await purchases.start() }
        }
        .modelContainer(Persistence.shared)
    }
}

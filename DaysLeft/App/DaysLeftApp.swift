import SwiftData
import SwiftUI

@main
struct DaysLeftApp: App {
    @State private var purchases = PurchaseManager()
    @State private var catalog = CatalogController()
    @State private var ads = AdCenter.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(purchases)
                .environment(catalog)
                .environment(ads)
                .task {
                    await purchases.start()
                    await catalog.refresh()
                    await ads.start(isPro: purchases.isPro)
                }
        }
        .modelContainer(Persistence.shared)
    }
}

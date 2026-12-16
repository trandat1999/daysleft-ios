import SwiftData
import SwiftUI
import UserNotifications

@main
struct DaysLeftApp: App {
    @State private var purchases = PurchaseManager()
    @State private var catalog = CatalogController()
    @State private var ads = AdCenter.shared

    init() {
        UNUserNotificationCenter.current().delegate = NotificationCenterDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(purchases)
                .environment(catalog)
                .environment(ads)
                .task {
                    await purchases.start()
                    await catalog.refresh()
                    await ads.start(isPro: purchases.isPro, onboardingDone: UserDefaults.standard.bool(forKey: "hasCompletedOnboarding"))
                }
        }
        .modelContainer(Persistence.shared)
    }
}

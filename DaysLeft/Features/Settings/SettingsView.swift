import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @Binding var router: AppRouter
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads

    @State private var notificationsOn = false
    @State private var syncEnabled = EntitlementStore.iCloudSyncRequested
    @State private var showRestartHint = false
    @State private var ignoreSyncChange = false

    var body: some View {
        Form {
            Section {
                if purchases.isPro {
                    Label("DaysLeft Pro is active", systemImage: "checkmark.seal")
                } else {
                    Button("Upgrade to Pro") {
                        router.showPaywall = true
                    }
                }
                Button("Restore Purchases") {
                    Task { await purchases.restore() }
                }
            } footer: {
                if let lastError = purchases.lastError {
                    Text(lastError)
                }
            }

            Section {
                Toggle("iCloud Sync", isOn: $syncEnabled)
                if showRestartHint {
                    Text("Restart DaysLeft to apply sync.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("iCloud Sync")
            } footer: {
                Text("Sync this device's events through your private iCloud. DaysLeft cannot read them.")
            }

            Section("Notifications") {
                if notificationsOn {
                    Text("Reminders are on")
                } else {
                    Button("Enable Reminders") {
                        Task { await enableNotifications() }
                    }
                }
                Button("Manage in Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }

            Section {
                Link("Terms", destination: AppConfig.termsURL)
                Link("Privacy", destination: AppConfig.privacyURL)
                Link("Help and Support", destination: AppConfig.supportURL)
                Link("Manage Subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                if ads.privacyOptionsRequired {
                    Button("Ad privacy choices") {
                        Task { await ads.presentPrivacyOptions() }
                    }
                }
            } header: {
                Text("Help and legal")
            } footer: {
                Text("Pro removes ads. Rewarded themes stay on this device and are not tied to an account.")
            }

            #if DEBUG
            Section("Debug") {
                Toggle("Test ads", isOn: debugAds)
                Toggle("Simulate Pro", isOn: debugBinding)
            }
            #endif

            Section {
                LabeledContent("Version", value: versionText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppColors.canvas)
        .navigationTitle("Settings")
        .onChange(of: syncEnabled) { _, newValue in
            if ignoreSyncChange {
                ignoreSyncChange = false
                return
            }
            if newValue && !purchases.isPro {
                ignoreSyncChange = true
                syncEnabled = false
                router.showPaywall = true
                return
            }
            EntitlementStore.iCloudSyncRequested = newValue
            showRestartHint = true
        }
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationsOn = settings.authorizationStatus == .authorized
        }
    }

    #if DEBUG
    private var debugAds: Binding<Bool> {
        Binding(
            get: { ads.debugForceTestAds },
            set: { ads.debugForceTestAds = $0 }
        )
    }

    private var debugBinding: Binding<Bool> {
        Binding(
            get: { EntitlementStore.debugForcePro },
            set: { purchases.setDebugForcePro($0) }
        )
    }
    #endif

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func enableNotifications() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            notificationsOn = (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            await UIApplication.shared.open(url)
        }
    }
}

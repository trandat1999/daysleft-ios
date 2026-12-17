import SwiftData
import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @Binding var router: AppRouter
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Environment(\.modelContext) private var modelContext

    @State private var notificationsOn = false
    @State private var pendingCount = 0
    @State private var syncEnabled = EntitlementStore.iCloudSyncRequested
    @State private var showRestartHint = false
    @State private var ignoreSyncChange = false
    #if DEBUG
    @State private var debugPingStatus: String?
    #endif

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
                } else if syncEnabled, let syncStatus {
                    Text(syncStatus)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("iCloud Sync")
            } footer: {
                Text("Sync this device's events through your private iCloud. DaysLeft cannot read them.")
            }

            Section {
                if notificationsOn {
                    Text("Reminders are on")
                    LabeledContent("Pending", value: "\(pendingCount)")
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
            } header: {
                Text("Notifications")
            } footer: {
                Text("Date-only events remind at 9:00. Timed events remind at the event time. Past reminder times are skipped.")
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
            Section {
                Toggle("Test ads", isOn: debugAds)
                Toggle("Simulate Pro", isOn: debugBinding)
                Button("Send test reminder in 1 minute") {
                    Task { await sendDebugPing() }
                }
                if let debugPingStatus {
                    Text(debugPingStatus)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Debug")
            } footer: {
                Text("Keeps the app open or lock the simulator — banners now show in the foreground too.")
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
            await refreshNotificationState()
        }
    }

    /// What sync is doing right now, decided when the store opened at launch.
    private var syncStatus: LocalizedStringKey? {
        switch Persistence.syncState {
        case .active:
            return "Events sync through your iCloud."
        case .noAccount:
            return "Sign in to iCloud in iOS Settings to sync. Events are saved on this device for now."
        case .failed:
            return "iCloud sync could not start. Events are saved on this device for now."
        case .needsPro:
            return "Sync is paused because Pro is not active. Events are saved on this device."
        case .off:
            return nil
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

    private func sendDebugPing() async {
        let ok = await NotificationScheduler.scheduleDebugPing(after: 60)
        debugPingStatus = ok
            ? String(localized: "Scheduled. Wait ~1 minute (banner shows even in-app).")
            : String(localized: "Enable reminders first, then try again.")
        await refreshNotificationState()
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
        EventActions.refreshReminders(modelContext)
        await refreshNotificationState()
    }

    private func refreshNotificationState() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        notificationsOn = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
        let pending = await center.pendingNotificationRequests()
        pendingCount = pending.count
    }
}

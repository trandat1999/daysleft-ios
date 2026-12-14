import SwiftUI

struct RootView: View {
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var router = AppRouter()
    @State private var reward: RewardOffer?
    @State private var showSoftUpdate = false

    var body: some View {
        NavigationStack(path: $router.path) {
            EventListView(router: $router)
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .detail(let id):
                        EventDetailView(eventID: id, router: $router)
                    case .settings:
                        SettingsView(router: $router)
                    }
                }
        }
        .tint(AppColors.accent)
        .sheet(isPresented: $router.showPaywall) {
            PaywallView()
                .environment(purchases)
                .environment(catalog)
        }
        .sheet(item: $router.editor) { mode in
            EventEditorView(mode: mode)
                .environment(purchases)
                .environment(catalog)
                .environment(ads)
                .modelContainer(Persistence.shared)
        }
        .sheet(item: $reward) { offer in
            RewardPromptView(offer: offer) { _ in }
                .environment(catalog)
                .environment(purchases)
                .environment(ads)
        }
        .sheet(isPresented: $showSoftUpdate) {
            UpdatePromptView(policy: catalog.config.update, forced: false) {
                CatalogDisk.dismissSoftUpdate(catalog.config.update.softMinVersion ?? AppVersion.current)
                showSoftUpdate = false
            }
            .presentationDetents([.medium])
        }
        .fullScreenCover(isPresented: forceUpdate) {
            UpdatePromptView(policy: catalog.config.update, forced: true) {}
        }
        .fullScreenCover(isPresented: onboardingPresented) {
            OnboardingView {
                hasCompletedOnboarding = true
            }
        }
        .onOpenURL(perform: open)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await purchases.refresh()
                await catalog.refresh()
                await ads.start(isPro: purchases.isPro)
            }
        }
        .onAppear {
            showSoftUpdate = shouldSuggestUpdate
        }
        .onChange(of: catalog.config.update.updateSuggested) { _, _ in
            showSoftUpdate = shouldSuggestUpdate
        }
    }

    private var forceUpdate: Binding<Bool> {
        Binding(
            get: { catalog.config.update.updateRequired },
            set: { _ in }
        )
    }

    private var shouldSuggestUpdate: Bool {
        let policy = catalog.config.update
        guard policy.updateSuggested, !policy.updateRequired else { return false }
        let token = policy.softMinVersion ?? AppVersion.current
        return CatalogDisk.dismissedSoftUpdate() != token
    }

    private var onboardingPresented: Binding<Bool> {
        Binding(
            get: { !hasCompletedOnboarding },
            set: { isPresented in
                if !isPresented { hasCompletedOnboarding = true }
            }
        )
    }

    private func open(_ url: URL) {
        guard url.scheme == "daysleft" else { return }
        switch url.host {
        case "paywall":
            router.showPaywall = true
        case "new":
            router.editor = .create
        case "reward":
            let kind = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if kind == "large-widget" {
                reward = catalog.largeWidgetOffer()
            }
        case "event":
            let raw = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let id = UUID(uuidString: raw) {
                router.path.append(AppRoute.detail(id))
            }
        default:
            break
        }
    }
}

import SwiftUI

struct RootView: View {
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Environment(\.modelContext) private var modelContext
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
            EventEditorView(mode: mode, initialThemeID: router.pendingThemeID)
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
                EventActions.refreshReminders(modelContext)
                Task {
                    // Let the onboarding cover finish closing before any consent dialog.
                    try? await Task.sleep(for: .milliseconds(600))
                    await ads.start(isPro: purchases.isPro, onboardingDone: true)
                }
            }
        }
        .sheet(isPresented: trackingPrimer) {
            TrackingPrimerView { ads.finishTrackingPrimer() }
                .presentationDetents([.medium])
                .interactiveDismissDisabled()
        }
        .onOpenURL(perform: open)
        .task {
            EventActions.refreshReminders(modelContext)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            EventActions.refreshReminders(modelContext)
            Task {
                await purchases.refresh()
                await catalog.refresh()
                await ads.start(isPro: purchases.isPro, onboardingDone: hasCompletedOnboarding)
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
        // A suggestion without a store link has nothing to offer, so it is skipped (same as Android).
        guard policy.updateSuggested, !policy.updateRequired, policy.storeURL != nil else { return false }
        let token = policy.softMinVersion ?? AppVersion.current
        return CatalogDisk.dismissedSoftUpdate() != token
    }

    private var trackingPrimer: Binding<Bool> {
        Binding(
            get: { ads.showsTrackingPrimer },
            set: { isPresented in
                if !isPresented { ads.finishTrackingPrimer() }
            }
        )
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
        guard let link = DaysLeftLink.parse(url) else { return }
        apply(link)
    }

    private func apply(_ link: DaysLeftLink) {
        switch link {
        case .paywall:
            router.showPaywall = true
        case .newEvent:
            router.pendingThemeID = nil
            router.editor = .create
        case .largeWidgetReward:
            if let offer = catalog.availableOffer(catalog.largeWidgetOffer(), isPro: purchases.isPro) {
                reward = offer
            } else {
                router.showPaywall = true
            }
        case .event(let id):
            router.path.append(AppRoute.detail(id))
        case .theme(let id):
            guard catalog.catalog.template(id: id) != nil else { return }
            router.pendingThemeID = id
            router.editor = .create
        }
    }
}

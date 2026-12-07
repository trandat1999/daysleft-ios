import SwiftUI

struct RootView: View {
    @Environment(PurchaseManager.self) private var purchases
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var router = AppRouter()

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
        .tint(Color(hex: "C73E66"))
        .sheet(isPresented: $router.showPaywall) {
            PaywallView()
                .environment(purchases)
        }
        .sheet(item: $router.editor) { mode in
            EventEditorView(mode: mode)
                .environment(purchases)
                .modelContainer(Persistence.shared)
        }
        .fullScreenCover(isPresented: onboardingPresented) {
            OnboardingView {
                hasCompletedOnboarding = true
            }
        }
        .onOpenURL(perform: open)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await purchases.refresh() }
        }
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

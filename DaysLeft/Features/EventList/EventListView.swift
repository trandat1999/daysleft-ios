import SafariServices
import SwiftData
import SwiftUI

struct EventListView: View {
    @Binding var router: AppRouter
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Environment(\.modelContext) private var modelContext
    @Query private var events: [Event]

    @State private var saveFailed = false
    @State private var reward: RewardOffer?
    @State private var hiddenCampaignID: String?
    @State private var webPage: WebPage?
    @ScaledMetric(relativeTo: .largeTitle) private var emptyIcon: CGFloat = 48

    private var sortedEvents: [Event] {
        let order = EventSorting.nearestFirst(events.map(EventSnapshot.init))
        let index = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1.id, $0) })
        return events.sorted { (index[$0.id] ?? 0) < (index[$1.id] ?? 0) }
    }

    var body: some View {
        Group {
            if events.isEmpty {
                emptyState
            } else {
                List {
                    if showsIntro {
                        Section {
                            notices
                            if !catalog.presetsForDevice().isEmpty {
                                presets
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 20))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }

                    ForEach(sortedEvents) { event in
                        Button {
                            router.path.append(AppRoute.detail(event.id))
                        } label: {
                            card(for: event)
                        }
                        .buttonStyle(.plain)
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                delete(event)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                event.isPinned.toggle()
                                saveFailed = !EventActions.commit(modelContext)
                            } label: {
                                Label(event.isPinned ? "Unpin" : "Pin", systemImage: event.isPinned ? "pin.slash" : "pin")
                            }
                            .tint(.orange)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(AppColors.canvas)
        .safeAreaInset(edge: .bottom) {
            // One stable container, so the banner is not torn down and reloaded when the
            // list switches between its empty and filled layouts.
            VStack(spacing: 0) {
                if let unit = ads.bannerUnitID(isPro: purchases.isPro) {
                    AdaptiveBannerView(adUnitID: unit)
                        .frame(maxWidth: .infinity)
                        .background(AppColors.canvas)
                }
            }
            .id("home-banner")
        }
        .navigationTitle("Days Left")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: AppRoute.settings) {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(String(localized: "Settings"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: addEvent) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(String(localized: "Add event"))
            }
        }
        .alert("Could not save. Try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
        .sheet(item: $webPage) { page in
            SafariView(url: page.url)
                .ignoresSafeArea()
        }
        .sheet(item: $reward) { offer in
            RewardPromptView(offer: offer) { _ in }
                .environment(catalog)
                .environment(purchases)
                .environment(ads)
        }
        .onAppear {
            ReviewPrompt.considerRequesting(eventCount: events.count)
            Task { await ads.showPendingInterstitial(isPro: purchases.isPro) }
        }
    }

    private var showsIntro: Bool {
        catalog.activeCampaigns().contains { $0.id != hiddenCampaignID }
            || !catalog.activeAnnouncements().isEmpty
            || expiredTemplate != nil
            || !catalog.presetsForDevice().isEmpty
    }

    @ViewBuilder
    private var notices: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let campaign = catalog.activeCampaigns().first(where: { $0.id != hiddenCampaignID }) {
                campaignBanner(campaign)
            }
            ForEach(catalog.activeAnnouncements()) { item in
                announcement(item)
            }
            if let expired = expiredTemplate {
                let offer = catalog.availableOffer(catalog.templateOffer(expired), isPro: purchases.isPro)
                Button {
                    if let offer {
                        reward = offer
                    } else {
                        router.showPaywall = true
                    }
                } label: {
                    Label(
                        offer != nil
                            ? String(localized: "\(expired.name) expired. Watch an ad to use it again.")
                            : String(localized: "\(expired.name) expired. Get Pro to use it again."),
                        systemImage: "clock.arrow.circlepath"
                    )
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(12)
                .background(AppColors.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var expiredTemplate: CatalogTemplate? {
        for event in events {
            let decision = catalog.decision(id: event.themeID, isPro: purchases.isPro)
            if decision.fellBack, (decision.block == .expired || decision.block == .needsReward),
               let original = catalog.catalog.template(id: event.themeID),
               original.access.tier == .rewarded {
                return original
            }
        }
        return nil
    }

    private func campaignBanner(_ campaign: CatalogCampaign) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(campaign.displayName)
                .font(.headline)
            if let text = campaign.displayBannerText, !text.isEmpty {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let action = CatalogAction.parse(campaign.actionUrl) {
                Button(campaign.displayActionLabel ?? String(localized: "Open")) {
                    open(action)
                }
                .font(.subheadline.weight(.semibold))
            }
            Button("Not now") { hiddenCampaignID = campaign.id }
                .font(.caption.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColors.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func announcement(_ item: AnnouncementItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.displayTitle)
                .font(.headline)
            Text(item.displayBody)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let action = CatalogAction.parse(item.actionUrl) {
                Button(item.displayActionLabel ?? String(localized: "Open")) {
                    open(action)
                }
                .font(.subheadline.weight(.semibold))
            }
            if item.dismissible {
                Button("Dismiss") { catalog.dismissAnnouncement(item.id) }
                    .font(.caption.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColors.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Add a holiday")
                .font(.subheadline.weight(.semibold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(catalog.presetsForDevice()) { preset in
                        Button(CategoryDisplay.presetTitle(preset)) { addPreset(preset) }
                            .buttonStyle(.bordered)
                            .font(.subheadline)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            notices
            Image(systemName: "heart.text.square")
                .font(.system(size: emptyIcon))
                .foregroundStyle(AppColors.accent)
                .accessibilityHidden(true)
            Text("Nothing here yet")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Add the day you're counting down to, or the day you started counting.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(action: addEvent) {
                Text("Create event")
                    .frame(maxWidth: 220)
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
            if !catalog.presetsForDevice().isEmpty {
                presets
                    .padding(.top, 12)
            }
            Spacer()
        }
        .padding(32)
    }

    private func card(for event: Event) -> some View {
        let snapshot = EventSnapshot(event: event)
        let theme = catalog.theme(id: snapshot.themeID, isPro: purchases.isPro)
        return CountdownView(snapshot: snapshot, theme: theme, layout: .small)
            .frame(maxWidth: .infinity)
            .frame(height: 168)
            .background(ThemeBackdrop(theme: theme, imageData: snapshot.backgroundImageData))
            .themeChrome(theme)
            .overlay(alignment: .topLeading) {
                if event.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2.weight(.bold))
                        .padding(6)
                        .background(.black.opacity(0.35), in: Circle())
                        .foregroundStyle(.white)
                        .padding(10)
                        .accessibilityLabel(String(localized: "Pinned"))
                }
            }
    }

    private func addEvent() {
        if catalog.canCreateEvent(existingCount: events.count, isPro: purchases.isPro) {
            router.pendingThemeID = nil
            router.editor = .create
        } else if !purchases.isPro && !catalog.ledger.extraSlotActive(now: .now),
                  let offer = catalog.availableOffer(catalog.extraSlotOffer(), isPro: purchases.isPro) {
            reward = offer
        } else {
            router.showPaywall = true
        }
    }

    private func addPreset(_ preset: CatalogPreset) {
        guard catalog.canCreateEvent(existingCount: events.count, isPro: purchases.isPro) else {
            addEvent()
            return
        }
        guard let date = PresetSchedule.nextDate(preset: preset, now: .now, calendar: .current) else { return }
        let stored = CategoryDisplay.stored(slug: preset.categoryId)
        let event = Event(
            title: preset.displayTitle,
            targetDate: date,
            mode: PresetSchedule.countMode(preset.mode),
            category: stored.0,
            categoryID: stored.1,
            emoji: preset.emoji,
            themeID: PresetTheme.id(
                preset: preset,
                catalog: catalog.catalog,
                fallback: catalog.decision(id: Theme.defaultID, isPro: purchases.isPro).template.id,
                canUse: { catalog.decision(id: $0.id, isPro: purchases.isPro).allowsSelection }
            ),
            repeatRule: PresetSchedule.repeatRule(preset.repeatRule)
        )
        modelContext.insert(event)
        saveFailed = !EventActions.commit(modelContext, notifyAds: true)
    }

    private func delete(_ event: Event) {
        modelContext.delete(event)
        saveFailed = !EventActions.commit(modelContext)
    }

    private func open(_ action: CatalogAction) {
        switch action {
        case .web(let url):
            webPage = WebPage(url: url)
        case .deepLink(let url):
            guard let link = DaysLeftLink.parse(url) else { return }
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
}

private struct WebPage: Identifiable {
    var id: String { url.absoluteString }
    var url: URL
}

private struct SafariView: UIViewControllerRepresentable {
    var url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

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
            if let unit = ads.bannerUnitID(isPro: purchases.isPro) {
                BannerAdView(adUnitID: unit)
                    .frame(height: 50)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.canvas)
            }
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
                Button {
                    reward = catalog.templateOffer(expired)
                } label: {
                    Label(
                        String(format: String(localized: "%@ expired. Watch an ad to use it again."), expired.name),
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
            Text(campaign.name)
                .font(.headline)
            if let text = campaign.bannerText, !text.isEmpty {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
            Text(item.title)
                .font(.headline)
            Text(item.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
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
                        Button(preset.title) { addPreset(preset) }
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
            router.editor = .create
        } else if !purchases.isPro && !catalog.ledger.extraSlotActive(now: .now) {
            reward = catalog.extraSlotOffer()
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
            title: preset.title,
            targetDate: date,
            mode: PresetSchedule.countMode(preset.mode),
            category: stored.0,
            categoryID: stored.1,
            themeID: catalog.decision(id: Theme.defaultID, isPro: purchases.isPro).template.id,
            repeatRule: PresetSchedule.repeatRule(preset.repeatRule)
        )
        modelContext.insert(event)
        saveFailed = !EventActions.commit(modelContext, notifyAds: true)
    }

    private func delete(_ event: Event) {
        modelContext.delete(event)
        saveFailed = !EventActions.commit(modelContext)
    }
}

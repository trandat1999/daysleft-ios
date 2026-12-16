import SwiftData
import SwiftUI

struct EventDetailView: View {
    let eventID: UUID
    @Binding var router: AppRouter

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Query private var events: [Event]
    @State private var reward: RewardOffer?

    @State private var showDeleteConfirm = false
    @State private var showShareChoices = false
    @State private var renderedShare: ShareImage?
    @State private var saveFailed = false
    @State private var shareFailed = false

    private var event: Event? {
        events.first { $0.id == eventID }
    }

    var body: some View {
        Group {
            if let event {
                detail(event)
            } else {
                ContentUnavailableView(
                    "Event",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text("This event is no longer here.")
                )
            }
        }
        .background(AppColors.canvas)
        .navigationTitle(event?.title ?? String(localized: "Event"))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Share", isPresented: $showShareChoices, titleVisibility: .visible) {
            Button(ShareFormat.story.title) { render(.story) }
            Button(ShareFormat.square.title) { render(.square) }
            if !catalog.shareIsClean(isPro: purchases.isPro) {
                Button("Remove watermark") {
                    if let offer = catalog.availableOffer(catalog.shareOffer(), isPro: purchases.isPro) {
                        reward = offer
                    } else {
                        router.showPaywall = true
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $renderedShare) { share in
            shareSheet(share)
        }
        .confirmationDialog("Delete this event?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { delete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the event, its widget, and its reminders.")
        }
        .alert("Could not save. Try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
        .alert("Could not make the image. Try again.", isPresented: $shareFailed) {
            Button("OK", role: .cancel) {}
        }
        .sheet(item: $reward) { offer in
            RewardPromptView(offer: offer) { granted in
                if granted { showShareChoices = true }
            }
            .environment(catalog)
            .environment(purchases)
            .environment(ads)
        }
    }

    private func detail(_ event: Event) -> some View {
        let snapshot = EventSnapshot(event: event)
        let decision = catalog.decision(id: snapshot.themeID, isPro: purchases.isPro)
        let theme = Theme(template: decision.template)
        let result = DateMath.evaluate(snapshot: snapshot)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if decision.fellBack, let original = catalog.catalog.template(id: snapshot.themeID) {
                    let offer = original.access.tier == .rewarded
                        ? catalog.availableOffer(catalog.templateOffer(original), isPro: purchases.isPro)
                        : nil
                    Button {
                        if let offer {
                            reward = offer
                        } else {
                            router.showPaywall = true
                        }
                    } label: {
                        Text(decision.block != .expired
                             ? String(localized: "This theme is locked. Unlock it to use it here.")
                             : offer != nil
                                ? String(localized: "This theme expired. Watch an ad to bring it back.")
                                : String(localized: "This theme expired. Get Pro to bring it back."))
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
                CountdownView(snapshot: snapshot, theme: theme, layout: .square, showsBranding: false)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(ThemeBackdrop(theme: theme, imageData: snapshot.backgroundImageData))
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    stat(String(localized: "Years"), result.years)
                    stat(String(localized: "Months"), result.months)
                    stat(String(localized: "Weeks"), result.weeks)
                    stat(String(localized: "Days"), result.totalDays)
                    if snapshot.includesTime {
                        stat(String(localized: "Hours"), result.hours)
                        stat(String(localized: "Minutes"), result.minutes)
                    }
                }

                if !CountCopy.breakdown(result).isEmpty {
                    Text(CountCopy.breakdown(result))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button {
                        router.editor = .edit(event.id)
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        showShareChoices = true
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    event.isPinned.toggle()
                    saveFailed = !EventActions.commit(modelContext)
                } label: {
                    Label(event.isPinned ? "Unpin" : "Pin", systemImage: event.isPinned ? "pin.slash" : "pin")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button("Delete", role: .destructive) {
                    showDeleteConfirm = true
                }
                .frame(maxWidth: .infinity)
            }
            .padding(20)
        }
    }

    private func stat(_ title: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(value)")
                .font(.title2.weight(.semibold))
                .accessibilityLabel("\(value) \(title)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColors.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func render(_ format: ShareFormat) {
        guard let event else { return }
        let clean = catalog.shareIsClean(isPro: purchases.isPro)
        if let image = ShareRenderer.image(
            snapshot: EventSnapshot(event: event),
            format: format,
            theme: catalog.theme(id: event.themeID, isPro: purchases.isPro),
            showsWatermark: !clean
        ) {
            renderedShare = ShareImage(image: image)
        } else {
            shareFailed = true
        }
    }

    private func shareSheet(_ share: ShareImage) -> some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(uiImage: share.image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                ShareLink(
                    item: share,
                    preview: SharePreview(event?.title ?? "DaysLeft", image: Image(uiImage: share.image))
                ) {
                    Text("Share")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(20)
            .background(AppColors.canvas)
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { renderedShare = nil }
                }
            }
        }
    }

    private func delete() {
        guard let event else { return }
        modelContext.delete(event)
        if EventActions.commit(modelContext) {
            dismiss()
        } else {
            saveFailed = true
        }
    }
}

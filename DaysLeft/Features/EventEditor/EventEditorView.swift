import PhotosUI
import SwiftData
import SwiftUI

struct EventEditorView: View {
    let mode: EditorMode
    var initialThemeID: String? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PurchaseManager.self) private var purchases
    @Environment(CatalogController.self) private var catalog
    @Environment(AdCenter.self) private var ads
    @Query private var events: [Event]

    @State private var didLoad = false
    @State private var draftID = UUID()
    @State private var name = ""
    @State private var emoji = ""
    @State private var targetDate = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var includesTime = false
    @State private var modeValue: CountMode = .auto
    @State private var category: EventCategory = .personal
    @State private var categoryID = EventCategory.personal.rawValue
    @State private var repeatRule: RepeatRule = .none
    @State private var themeID = Theme.defaultID
    @State private var photoData: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var isPinned = false
    @State private var notifyOnDay = true
    @State private var notifyOneDay = true
    @State private var notifyOneWeek = false
    @State private var notifyThirty = false
    @State private var showPaywall = false
    @State private var reward: RewardOffer?
    @State private var saveFailed = false

    private let suggestedEmoji = ["💌", "🌷", "🎂", "✈️", "🎓", "💍", "🏠", "🎄"]

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var draft: EventSnapshot {
        EventSnapshot(
            id: draftID,
            title: trimmedName.isEmpty ? String(localized: "Event") : trimmedName,
            targetDate: targetDate,
            includesTime: includesTime,
            mode: modeValue,
            category: category,
            categoryID: categoryID,
            emoji: cleanedEmoji(emoji),
            themeID: themeID,
            backgroundImageData: photoData,
            repeatRule: repeatRule,
            notifyOffsets: offsets,
            isPinned: isPinned
        )
    }

    private var offsets: [Int] {
        var values: [Int] = []
        if notifyThirty { values.append(30) }
        if notifyOneWeek { values.append(7) }
        if notifyOneDay { values.append(1) }
        if notifyOnDay { values.append(0) }
        return values
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    let theme = catalog.theme(id: themeID, isPro: purchases.isPro)
                    CountdownView(snapshot: draft, theme: theme, layout: .small)
                        .frame(height: 168)
                        .background(ThemeBackdrop(theme: theme, imageData: photoData))
                        .themeChrome(theme, shadowed: false)
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .accessibilityHidden(true)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Emoji", text: $emoji)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestedEmoji, id: \.self) { item in
                                Button(item) { emoji = item }
                                    .buttonStyle(.bordered)
                                    .accessibilityLabel(item)
                            }
                        }
                    }
                } footer: {
                    if trimmedName.isEmpty {
                        Text("Name is required")
                    }
                }

                Section {
                    Toggle("Include time", isOn: $includesTime)
                    DatePicker(
                        "Date",
                        selection: $targetDate,
                        displayedComponents: includesTime ? [.date, .hourAndMinute] : [.date]
                    )
                } footer: {
                    if repeatRule.isLunar {
                        Text("\(LunarCalendar.label(for: targetDate)). It repeats on this lunar date.")
                    }
                }

                Section {
                    Picker("Category", selection: $categoryID) {
                        ForEach(categoryChoices, id: \.id) { item in
                            Label(CategoryDisplay.title(for: item), systemImage: CategoryDisplay.symbol(for: item)).tag(item.id)
                        }
                    }
                    Picker("Mode", selection: $modeValue) {
                        ForEach(CountMode.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    Picker("Repeat", selection: $repeatRule) {
                        ForEach(RepeatRule.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section {
                    Toggle("On the day", isOn: $notifyOnDay)
                    Toggle("1 day before", isOn: $notifyOneDay)
                    Toggle("1 week before", isOn: $notifyOneWeek)
                    Toggle("30 days before", isOn: $notifyThirty)
                } header: {
                    Text("Reminders")
                } footer: {
                    Text(reminderFooter)
                }

                Section("Theme") {
                    NavigationLink {
                        ThemeGalleryView(selection: $themeID) {
                            showPaywall = true
                        }
                    } label: {
                        ThemeSummaryRow(themeID: themeID)
                    }
                }

                Section("Photo") {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Photo", systemImage: "photo")
                    }
                    if photoData != nil {
                        Button("Remove photo", role: .destructive) {
                            photoData = nil
                            photoItem = nil
                        }
                    }
                }

                Section {
                    Toggle("Pinned to top", isOn: $isPinned)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppColors.canvas)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .onAppear {
                guard case .create = mode, let initialThemeID, catalog.catalog.template(id: initialThemeID) != nil else { return }
                themeID = initialThemeID
            }
            .onChange(of: editingEvent?.id, initial: true) { _, _ in
                guard !didLoad, let event = editingEvent else { return }
                load(event)
                didLoad = true
            }
            .onChange(of: photoItem?.itemIdentifier) { _, _ in
                guard let item = photoItem else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let jpeg = ImageCompressor.jpegData(from: data) {
                        photoData = jpeg
                    }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environment(purchases)
                    .environment(catalog)
            }
            .sheet(item: $reward) { offer in
                RewardPromptView(offer: offer) { granted in
                    if granted, case .template(let id) = offer.kind {
                        themeID = id
                    }
                }
                .environment(catalog)
                .environment(purchases)
                .environment(ads)
            }
            .onChange(of: categoryID) { _, newValue in
                let stored = CategoryDisplay.stored(slug: newValue)
                category = stored.0
                if categoryID != stored.1 {
                    categoryID = stored.1
                }
            }
            .alert("Could not save. Try again.", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var title: String {
        switch mode {
        case .create: String(localized: "New event")
        case .edit: String(localized: "Edit event")
        }
    }

    private var reminderFooter: String {
        if includesTime {
            return String(localized: "Reminders fire at the event time, shifted by the number of days you pick. Times already in the past are skipped.")
        }
        return String(localized: "Without a time, reminders fire at 9:00 on that day. If 9:00 has already passed, that reminder is skipped.")
    }

    private var editingEvent: Event? {
        guard case .edit(let id) = mode else { return nil }
        return events.first { $0.id == id }
    }

    private func load(_ event: Event) {
        draftID = event.id
        name = event.title
        emoji = event.emoji ?? ""
        targetDate = event.targetDate
        includesTime = event.includesTime
        modeValue = event.mode
        category = event.category
        categoryID = event.categoryID.isEmpty ? event.category.rawValue : event.categoryID
        repeatRule = event.repeatRule
        themeID = event.themeID
        photoData = event.backgroundImageData
        isPinned = event.isPinned
        notifyOnDay = event.notifyOffsets.contains(0)
        notifyOneDay = event.notifyOffsets.contains(1)
        notifyOneWeek = event.notifyOffsets.contains(7)
        notifyThirty = event.notifyOffsets.contains(30)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        let decision = catalog.decision(id: themeID, isPro: purchases.isPro)
        guard decision.allowsSelection else {
            if let original = catalog.catalog.template(id: themeID), original.access.tier == .rewarded,
               let offer = catalog.availableOffer(catalog.templateOffer(original), isPro: purchases.isPro) {
                reward = offer
            } else {
                showPaywall = true
            }
            return
        }

        let event: Event
        switch mode {
        case .create:
            guard catalog.canCreateEvent(existingCount: events.count, isPro: purchases.isPro) else {
                if !purchases.isPro && !catalog.ledger.extraSlotActive(now: .now),
                   let offer = catalog.availableOffer(catalog.extraSlotOffer(), isPro: purchases.isPro) {
                    reward = offer
                } else {
                    showPaywall = true
                }
                return
            }
            event = Event(id: draftID, title: trimmedName, targetDate: targetDate)
            modelContext.insert(event)
        case .edit:
            guard let existing = editingEvent else { return }
            event = existing
            event.title = trimmedName
            event.targetDate = targetDate
        }

        event.includesTime = includesTime
        event.mode = modeValue
        event.category = category
        event.categoryID = categoryID
        event.emoji = cleanedEmoji(emoji)
        event.themeID = themeID
        event.backgroundImageData = photoData
        event.repeatRule = repeatRule
        event.notifyOffsets = offsets
        event.isPinned = isPinned

        if EventActions.commit(modelContext, notifyAds: true) {
            dismiss()
        } else {
            saveFailed = true
        }
    }

    private var categoryChoices: [CatalogCategory] {
        let remote = CatalogOrder.categories(catalog.catalog.categories)
        if !remote.isEmpty { return remote }
        return EventCategory.allCases.enumerated().map { index, item in
            CatalogCategory(id: item.rawValue, name: item.title, sortOrder: index, updatedAt: nil)
        }
    }

    private func cleanedEmoji(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(4))
    }
}

import PhotosUI
import SwiftData
import SwiftUI

struct EventEditorView: View {
    let mode: EditorMode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PurchaseManager.self) private var purchases
    @Query private var events: [Event]

    @State private var didLoad = false
    @State private var draftID = UUID()
    @State private var name = ""
    @State private var emoji = ""
    @State private var targetDate = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var includesTime = false
    @State private var modeValue: CountMode = .auto
    @State private var category: EventCategory = .personal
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
    @State private var saveFailed = false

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
                    let theme = Theme.byID(themeID)
                    CountdownView(snapshot: draft, theme: theme, layout: .small)
                        .frame(height: 168)
                        .background(ThemeBackdrop(theme: theme, imageData: photoData))
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .accessibilityHidden(true)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Emoji", text: $emoji)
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
                }

                Section {
                    Picker("Category", selection: $category) {
                        ForEach(EventCategory.allCases) { item in
                            Label(item.title, systemImage: item.symbolName).tag(item)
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

                Section("Reminders") {
                    Toggle("On the day", isOn: $notifyOnDay)
                    Toggle("1 day before", isOn: $notifyOneDay)
                    Toggle("1 week before", isOn: $notifyOneWeek)
                    Toggle("30 days before", isOn: $notifyThirty)
                }

                Section("Theme") {
                    ThemePickerView(selection: $themeID, isPro: purchases.isPro) {
                        showPaywall = true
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
        let theme = Theme.byID(themeID)
        guard FreeTier.canUseTheme(isPremium: theme.isPremium, isPro: purchases.isPro) else {
            showPaywall = true
            return
        }

        let event: Event
        switch mode {
        case .create:
            guard FreeTier.canCreateEvent(existingCount: events.count, isPro: purchases.isPro) else {
                showPaywall = true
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
        event.emoji = cleanedEmoji(emoji)
        event.themeID = themeID
        event.backgroundImageData = photoData
        event.repeatRule = repeatRule
        event.notifyOffsets = offsets
        event.isPinned = isPinned

        if EventActions.commit(modelContext) {
            dismiss()
        } else {
            saveFailed = true
        }
    }

    private func cleanedEmoji(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(4))
    }
}

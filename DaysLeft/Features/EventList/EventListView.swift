import SwiftData
import SwiftUI

struct EventListView: View {
    @Binding var router: AppRouter
    @Environment(PurchaseManager.self) private var purchases
    @Environment(\.modelContext) private var modelContext
    @Query private var events: [Event]
    @State private var saveFailed = false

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
                    ForEach(sortedEvents) { event in
                        NavigationLink(value: AppRoute.detail(event.id)) {
                            card(for: event)
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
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
        .onAppear {
            ReviewPrompt.considerRequesting(eventCount: events.count)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "heart.text.square")
                .font(.system(size: 48))
                .foregroundStyle(Color(hex: "C73E66"))
                .accessibilityHidden(true)
            Text("Nothing here yet")
                .font(.title2.weight(.semibold))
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
            Spacer()
        }
        .padding(32)
    }

    private func card(for event: Event) -> some View {
        let snapshot = EventSnapshot(event: event)
        let theme = Theme.byID(snapshot.themeID)
        return CountdownView(snapshot: snapshot, theme: theme, layout: .small)
            .frame(maxWidth: .infinity)
            .frame(height: 168)
            .background(ThemeBackdrop(theme: theme, imageData: snapshot.backgroundImageData))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .accessibilityHint(event.isPinned ? String(localized: "Pinned") : "")
    }

    private func addEvent() {
        if FreeTier.canCreateEvent(existingCount: events.count, isPro: purchases.isPro) {
            router.editor = .create
        } else {
            router.showPaywall = true
        }
    }

    private func delete(_ event: Event) {
        modelContext.delete(event)
        saveFailed = !EventActions.commit(modelContext)
    }
}

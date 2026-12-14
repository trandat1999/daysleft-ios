import AppIntents
import SwiftUI
import WidgetKit

struct EventWidgetEntry: TimelineEntry {
    var date: Date
    var events: [EventSnapshot]
    var selectedID: String?
    var isPro: Bool
    var isPreview: Bool
}

struct EventWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "com.datnuclear.daysleft.event",
            intent: SelectEventIntent.self,
            provider: EventTimelineProvider()
        ) { entry in
            EventWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Countdown")
        .description("Days until the moments you care about.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
        .contentMarginsDisabled()
    }
}

struct EventTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> EventWidgetEntry {
        EventWidgetEntry(
            date: .now,
            events: EventSnapshot.gallerySamples(),
            selectedID: nil,
            isPro: true,
            isPreview: true
        )
    }

    func snapshot(for configuration: SelectEventIntent, in context: Context) async -> EventWidgetEntry {
        let real = WidgetEventLoader.snapshots()
        let events = real.isEmpty ? EventSnapshot.gallerySamples() : trim(real, selectedID: configuration.event?.id)
        return EventWidgetEntry(
            date: .now,
            events: events,
            selectedID: configuration.event?.id,
            isPro: EntitlementStore.isPro || real.isEmpty,
            isPreview: true
        )
    }

    func timeline(for configuration: SelectEventIntent, in context: Context) async -> Timeline<EventWidgetEntry> {
        let now = Date()
        let calendar = Calendar.current
        let events = trim(WidgetEventLoader.snapshots(), selectedID: configuration.event?.id)
        let selectedID = configuration.event?.id
        let entry = EventWidgetEntry(
            date: now,
            events: events,
            selectedID: selectedID,
            isPro: EntitlementStore.isPro,
            isPreview: false
        )
        let midnight = nextMidnight(after: now, calendar: calendar)
        let midnightEntry = EventWidgetEntry(
            date: midnight,
            events: events,
            selectedID: selectedID,
            isPro: entry.isPro,
            isPreview: false
        )

        // One reload at midnight, or when a sub-24-hour timer finishes.
        // The system animates Text timer style itself, so this does not tick every minute.
        var refresh = midnight
        if let selected = selectedEvent(in: events, selectedID: selectedID) {
            let math = DateMath.evaluate(snapshot: selected, now: now, calendar: calendar)
            if math.showsLiveTimer, math.referenceDate > now {
                refresh = min(math.referenceDate, midnight)
            }
        }
        return Timeline(entries: [entry, midnightEntry], policy: .after(refresh))
    }

    private func trim(_ events: [EventSnapshot], selectedID: String?) -> [EventSnapshot] {
        events.enumerated().map { index, event in
            let keep = event.id.uuidString == selectedID || (selectedID == nil && index == 0)
            return keep ? event : event.withoutImage()
        }
    }

    private func selectedEvent(in events: [EventSnapshot], selectedID: String?) -> EventSnapshot? {
        if let selectedID, let match = events.first(where: { $0.id.uuidString == selectedID }) {
            return match
        }
        return events.first
    }

    private func nextMidnight(after date: Date, calendar: Calendar) -> Date {
        calendar.nextDate(
            after: date,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? date.addingTimeInterval(86_400)
    }
}

struct EventWidgetEntryView: View {
    var entry: EventWidgetEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var isAccented: Bool {
        renderingMode != .fullColor
    }

    private var selected: EventSnapshot? {
        if let id = entry.selectedID,
           let match = entry.events.first(where: { $0.id.uuidString == id }) {
            return match
        }
        return entry.events.first
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(for: .widget) { background }
            .containerBackgroundRemovable(false)
            .widgetURL(link)
    }

    @ViewBuilder
    private var content: some View {
            if family.isLockScreen {
            if let selected, !entry.events.isEmpty {
                CountdownView(
                    snapshot: selected,
                    theme: theme(for: selected),
                    layout: family.countdownLayout,
                    now: entry.date,
                    isAccented: isAccented
                )
            } else {
                Text("DaysLeft")
                    .font(.headline)
                    .widgetAccentable()
            }
        } else if entry.events.isEmpty {
            emptyState
        } else if family == .systemLarge {
            large
        } else if let selected {
            CountdownView(
                snapshot: selected,
                theme: theme(for: selected),
                layout: family.countdownLayout,
                now: entry.date,
                isAccented: isAccented
            )
        } else {
            emptyState
        }
    }

    private var largeUnlocked: Bool {
        entry.isPro || entry.isPreview || CatalogStore.shared.ledger().largeWidgetActive(now: entry.date)
    }

    private func theme(for event: EventSnapshot) -> Theme {
        CatalogStore.shared.resolvedTheme(id: event.themeID, isPro: entry.isPro || entry.isPreview, now: entry.date)
    }

    private var large: some View {
        let limit = largeUnlocked ? 5 : 1
        let rows = Array(entry.events.prefix(limit))
        return VStack(alignment: .leading, spacing: 8) {
            Text("Coming up")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.72))
                .widgetAccentable()
            ForEach(rows) { event in
                let theme = theme(for: event)
                CountdownView(
                    snapshot: event.withoutImage(),
                    theme: theme,
                    layout: .row,
                    now: entry.date,
                    isAccented: isAccented
                )
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background {
                    ThemeBackdrop(theme: theme, imageData: nil, isAccented: isAccented)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if !largeUnlocked {
                Label("Unlock the large widget", systemImage: "lock.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            }
        }
        .padding(12)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("No events yet")
                .font(.headline)
            Text("Open DaysLeft to add one.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
    }

    @ViewBuilder
    private var background: some View {
        if family.isLockScreen {
            AccessoryWidgetBackground()
        } else if entry.events.isEmpty {
            ThemeBackdrop(theme: .sunset, imageData: nil, isAccented: isAccented)
        } else if family == .systemLarge {
            Color(hex: "141210")
        } else if let selected {
            ThemeBackdrop(
                theme: theme(for: selected),
                imageData: isAccented ? nil : selected.backgroundImageData,
                isAccented: isAccented
            )
        } else {
            ThemeBackdrop(theme: .sunset, imageData: nil, isAccented: isAccented)
        }
    }

    private var link: URL? {
        if entry.events.isEmpty {
            return URL(string: "daysleft://new")
        }
        if family == .systemLarge && !largeUnlocked {
            return URL(string: "daysleft://reward/large-widget")
        }
        if let selected {
            return URL(string: "daysleft://event/\(selected.id.uuidString)")
        }
        return URL(string: "daysleft://new")
    }
}

private extension WidgetFamily {
    var isLockScreen: Bool {
        switch self {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline:
            return true
        default:
            return false
        }
    }

    var countdownLayout: CountdownLayout {
        switch self {
        case .systemMedium: .medium
        case .systemLarge: .row
        case .accessoryCircular: .circular
        case .accessoryRectangular: .rectangular
        case .accessoryInline: .inline
        default: .small
        }
    }
}

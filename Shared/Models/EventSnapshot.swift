import Foundation

/// Value type shared by the app, the widget timeline, and notifications.
/// Widget timelines must not keep a live SwiftData model.
struct EventSnapshot: Identifiable, Hashable, Sendable {
    var id: UUID
    var title: String
    var targetDate: Date
    var includesTime: Bool
    var mode: CountMode
    var category: EventCategory
    var categoryID: String
    var emoji: String?
    var themeID: String
    var backgroundImageData: Data?
    var repeatRule: RepeatRule
    var notifyOffsets: [Int]
    var isPinned: Bool
    var createdAt: Date

    init(
        id: UUID,
        title: String,
        targetDate: Date,
        includesTime: Bool = false,
        mode: CountMode = .auto,
        category: EventCategory = .personal,
        categoryID: String = "",
        emoji: String? = nil,
        themeID: String = Theme.defaultID,
        backgroundImageData: Data? = nil,
        repeatRule: RepeatRule = .none,
        notifyOffsets: [Int] = [1, 0],
        isPinned: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.includesTime = includesTime
        self.mode = mode
        self.category = category
        self.categoryID = categoryID
        self.emoji = emoji
        self.themeID = themeID
        self.backgroundImageData = backgroundImageData
        self.repeatRule = repeatRule
        self.notifyOffsets = notifyOffsets
        self.isPinned = isPinned
        self.createdAt = createdAt
    }

    init(event: Event) {
        id = event.id
        title = event.title
        targetDate = event.targetDate
        includesTime = event.includesTime
        mode = event.mode
        category = event.category
        categoryID = event.categoryID
        emoji = event.emoji
        themeID = event.themeID
        backgroundImageData = event.backgroundImageData
        repeatRule = event.repeatRule
        notifyOffsets = event.notifyOffsets
        isPinned = event.isPinned
        createdAt = event.createdAt
    }

    var resolvedCategoryID: String {
        categoryID.isEmpty ? category.rawValue : categoryID
    }

    func withoutImage() -> EventSnapshot {
        var copy = self
        copy.backgroundImageData = nil
        return copy
    }
}

extension EventSnapshot {
    static let seeYouAgainID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000001")!
    static let metYouID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000002")!
    static let flightHomeID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000003")!

    static func gallerySamples(now: Date = .now, calendar: Calendar = .current) -> [EventSnapshot] {
        let start = calendar.startOfDay(for: now)
        return [
            EventSnapshot(
                id: seeYouAgainID,
                title: String(localized: "See you again"),
                targetDate: calendar.date(byAdding: .day, value: 24, to: start) ?? now,
                mode: .countdown,
                category: .love,
                emoji: "💌",
                themeID: "sunset",
                isPinned: true,
                createdAt: now
            ),
            EventSnapshot(
                id: metYouID,
                title: String(localized: "The day we met"),
                targetDate: calendar.date(byAdding: .day, value: -128, to: start) ?? now,
                mode: .countUp,
                category: .love,
                emoji: "🌷",
                themeID: "polaroid",
                repeatRule: .yearly,
                createdAt: calendar.date(byAdding: .day, value: -128, to: start) ?? now
            ),
            EventSnapshot(
                id: flightHomeID,
                title: String(localized: "Flight home"),
                targetDate: calendar.date(byAdding: .day, value: 6, to: start) ?? now,
                mode: .countdown,
                category: .travel,
                emoji: "✈️",
                themeID: "calendar",
                createdAt: now
            )
        ]
    }
}

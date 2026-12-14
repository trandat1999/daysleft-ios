import Foundation
import SwiftData

/// Stored event. Every property has a default and nothing is unique so the
/// same model can move to CloudKit later without a migration surprise.
@Model
final class Event {
    var id: UUID = UUID()
    var title: String = ""
    var targetDate: Date = Date.now
    var includesTime: Bool = false
    var mode: CountMode = CountMode.auto
    var category: EventCategory = EventCategory.personal
    /// Catalog category slug. Empty means `category.rawValue`.
    var categoryID: String = ""
    var emoji: String? = nil
    var themeID: String = "sunset"
    @Attribute(.externalStorage) var backgroundImageData: Data? = nil
    var repeatRule: RepeatRule = RepeatRule.none
    var notifyOffsets: [Int] = [1, 0]
    var isPinned: Bool = false
    var sortOrder: Int = 0
    var createdAt: Date = Date.now

    init(
        id: UUID = UUID(),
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
        sortOrder: Int = 0,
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
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }
}

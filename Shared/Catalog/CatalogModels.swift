import Foundation

enum AccessTier: String, Codable, Equatable, Sendable {
    case free = "FREE"
    case rewarded = "REWARDED"
    case pro = "PRO"
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = AccessTier(rawValue: raw) ?? .unknown
    }
}

struct TemplateAccess: Codable, Equatable, Sendable {
    var tier: AccessTier
    var unlockDays: Int?

    init(tier: AccessTier, unlockDays: Int? = nil) {
        self.tier = tier
        self.unlockDays = unlockDays
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tier = try container.decodeIfPresent(AccessTier.self, forKey: .tier) ?? .unknown
        unlockDays = try container.decodeIfPresent(Int.self, forKey: .unlockDays)
    }
}

struct MinAppVersion: Codable, Equatable, Sendable {
    var ios: String?
    var android: String?
}

struct CatalogTemplate: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var description: String?
    var tags: [String]
    var collectionId: String?
    var access: TemplateAccess
    var platforms: [String]
    var minAppVersion: MinAppVersion?
    var revision: Int
    var updatedAt: Date?
    var definition: TemplateDefinition

    var unlockDays: Int { access.unlockDays ?? 3 }
}

struct CatalogCollection: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var description: String?
    var sortOrder: Int
    var updatedAt: Date?
}

struct CatalogCampaign: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var description: String?
    var bannerText: String?
    var bannerImageUrl: String?
    var startsAt: Date?
    var endsAt: Date?
    var templateIds: [String]
    var packIds: [String]
    var updatedAt: Date?

    func contains(_ instant: Date) -> Bool {
        if let startsAt, instant < startsAt { return false }
        if let endsAt, instant > endsAt { return false }
        return startsAt != nil || endsAt != nil
    }
}

enum PackKind: String, Codable, Equatable, Sendable {
    case sticker = "STICKER"
    case background = "BACKGROUND"
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = PackKind(rawValue: raw) ?? PackKind(rawValue: raw.uppercased()) ?? .unknown
    }
}

struct PackAsset: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String?
    var emoji: String?
    var imageUrl: String?
}

struct CatalogPack: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var description: String?
    var kind: PackKind
    var access: TemplateAccess
    var platforms: [String]
    var minAppVersion: MinAppVersion?
    var coverImageUrl: String?
    var items: [PackAsset]
    var sortOrder: Int
    var updatedAt: Date?

    var unlockDays: Int { access.unlockDays ?? 3 }
}

enum PresetDateRule: String, Codable, Equatable, Sendable {
    case fixedAnnual
    case fixedDate
    case nthWeekday
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = PresetDateRule(rawValue: raw) ?? .unknown
    }
}

struct CatalogPreset: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var country: String
    var categoryId: String
    var mode: String
    var repeatRule: String
    var dateRule: PresetDateRule
    var month: Int?
    var day: Int?
    var nth: Int?
    var weekday: Int?
    var date: String?
    var sortOrder: Int
    var updatedAt: Date?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        country = try container.decodeIfPresent(String.self, forKey: .country) ?? ""
        categoryId = try container.decodeIfPresent(String.self, forKey: .categoryId) ?? "other"
        mode = try container.decodeIfPresent(String.self, forKey: .mode) ?? "countdown"
        repeatRule = try container.decodeIfPresent(String.self, forKey: .repeat) ?? "none"
        dateRule = try container.decodeIfPresent(PresetDateRule.self, forKey: .dateRule) ?? .unknown
        month = try container.decodeIfPresent(Int.self, forKey: .month)
        day = try container.decodeIfPresent(Int.self, forKey: .day)
        nth = try container.decodeIfPresent(Int.self, forKey: .nth)
        weekday = try container.decodeIfPresent(Int.self, forKey: .weekday)
        date = try container.decodeIfPresent(String.self, forKey: .date)
        sortOrder = try container.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(country, forKey: .country)
        try container.encode(categoryId, forKey: .categoryId)
        try container.encode(mode, forKey: .mode)
        try container.encode(repeatRule, forKey: .repeat)
        try container.encode(dateRule, forKey: .dateRule)
        try container.encodeIfPresent(month, forKey: .month)
        try container.encodeIfPresent(day, forKey: .day)
        try container.encodeIfPresent(nth, forKey: .nth)
        try container.encodeIfPresent(weekday, forKey: .weekday)
        try container.encodeIfPresent(date, forKey: .date)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, country, categoryId, mode, dateRule, month, day, nth, weekday, date, sortOrder, updatedAt
        case `repeat` = "repeat"
    }
}

struct CatalogCategory: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var sortOrder: Int
    var updatedAt: Date?
}

struct RemovedIDs: Decodable, Equatable, Sendable {
    var templates: [String]
    var collections: [String]
    var campaigns: [String]
    var packs: [String]
    var presets: [String]
    var eventCategories: [String]

    static let empty = RemovedIDs(
        templates: [], collections: [], campaigns: [], packs: [], presets: [], eventCategories: []
    )

    init(
        templates: [String] = [],
        collections: [String] = [],
        campaigns: [String] = [],
        packs: [String] = [],
        presets: [String] = [],
        eventCategories: [String] = []
    ) {
        self.templates = templates
        self.collections = collections
        self.campaigns = campaigns
        self.packs = packs
        self.presets = presets
        self.eventCategories = eventCategories
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        templates = try container.decodeIfPresent([String].self, forKey: .templates) ?? []
        collections = try container.decodeIfPresent([String].self, forKey: .collections) ?? []
        campaigns = try container.decodeIfPresent([String].self, forKey: .campaigns) ?? []
        packs = try container.decodeIfPresent([String].self, forKey: .packs) ?? []
        presets = try container.decodeIfPresent([String].self, forKey: .presets) ?? []
        eventCategories = try container.decodeIfPresent([String].self, forKey: .eventCategories) ?? []
    }
}

struct CatalogResponse: Decodable, Equatable, Sendable {
    var catalogVersion: Int
    var mode: String
    var serverTime: Date
    var templates: [CatalogTemplate]
    var collections: [CatalogCollection]
    var campaigns: [CatalogCampaign]
    var packs: [CatalogPack]
    var presets: [CatalogPreset]
    var eventCategories: [CatalogCategory]
    var removed: RemovedIDs?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        catalogVersion = try container.decodeIfPresent(Int.self, forKey: .catalogVersion) ?? 1
        mode = try container.decodeIfPresent(String.self, forKey: .mode) ?? "snapshot"
        serverTime = try container.decodeIfPresent(Date.self, forKey: .serverTime) ?? .now
        templates = try container.decodeIfPresent([CatalogTemplate].self, forKey: .templates) ?? []
        collections = try container.decodeIfPresent([CatalogCollection].self, forKey: .collections) ?? []
        campaigns = try container.decodeIfPresent([CatalogCampaign].self, forKey: .campaigns) ?? []
        packs = try container.decodeIfPresent([CatalogPack].self, forKey: .packs) ?? []
        presets = try container.decodeIfPresent([CatalogPreset].self, forKey: .presets) ?? []
        eventCategories = try container.decodeIfPresent([CatalogCategory].self, forKey: .eventCategories) ?? []
        removed = try container.decodeIfPresent(RemovedIDs.self, forKey: .removed)
    }
}

struct CatalogSnapshot: Codable, Equatable, Sendable {
    var catalogVersion: Int
    var serverTime: Date
    var templates: [CatalogTemplate]
    var collections: [CatalogCollection]
    var campaigns: [CatalogCampaign]
    var packs: [CatalogPack]
    var presets: [CatalogPreset]
    var categories: [CatalogCategory]

    func template(id: String) -> CatalogTemplate? {
        templates.first { $0.id == id }
    }

    func activeCampaigns(at instant: Date) -> [CatalogCampaign] {
        campaigns.filter { $0.contains(instant) }
    }

    func activeAnnouncementsStandIn() -> [CatalogCampaign] { [] }
}

struct PaywallCopy: Codable, Equatable, Sendable {
    var headline: String?
    var subhead: String?
    var highlightProduct: String?
    var showOnLockedTemplate: Bool?
    var showOnEventLimit: Bool?
    var showOnLargeWidget: Bool?
    var showOnShareExport: Bool?
    var features: [String]?
}

struct FreeTierConfig: Codable, Equatable, Sendable {
    var maxEvents: Int
}

struct ProProducts: Codable, Equatable, Sendable {
    var monthly: String
    var yearly: String
    var lifetime: String
}

struct ProConfig: Codable, Equatable, Sendable {
    var entitlement: String
    var removesAds: Bool
    var unlocksAllTemplates: Bool
    var products: ProProducts
}

struct RewardedUnlockConfig: Codable, Equatable, Sendable {
    var largeWidgetDays: Int
    var extraEventSlotDays: Int
    var shareExportDays: Int
}

struct AdPlacement: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var enabled: Bool
    var adUnitId: String
    var capPerSession: Int?
    var capPerDay: Int?
    var minIntervalSeconds: Int

    init(
        id: String,
        enabled: Bool,
        adUnitId: String,
        capPerSession: Int?,
        capPerDay: Int?,
        minIntervalSeconds: Int
    ) {
        self.id = id
        self.enabled = enabled
        self.adUnitId = adUnitId
        self.capPerSession = capPerSession
        self.capPerDay = capPerDay
        self.minIntervalSeconds = minIntervalSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        adUnitId = try container.decodeIfPresent(String.self, forKey: .adUnitId) ?? ""
        capPerSession = try container.decodeIfPresent(Int.self, forKey: .capPerSession)
        capPerDay = try container.decodeIfPresent(Int.self, forKey: .capPerDay)
        minIntervalSeconds = try container.decodeIfPresent(Int.self, forKey: .minIntervalSeconds) ?? 0
    }
}

struct AdsConfig: Codable, Equatable, Sendable {
    var masterEnabled: Bool
    var placements: [AdPlacement]

    func placement(id: String) -> AdPlacement? {
        placements.first { $0.id == id }
    }
}

struct AnnouncementItem: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var body: String
    var imageUrl: String?
    var startsAt: Date?
    var endsAt: Date?
    var platforms: [String]
    var dismissible: Bool
    var updatedAt: Date?

    func contains(_ instant: Date) -> Bool {
        if let startsAt, instant < startsAt { return false }
        if let endsAt, instant > endsAt { return false }
        return true
    }
}

struct UpdatePolicy: Codable, Equatable, Sendable {
    var minVersion: String?
    var softMinVersion: String?
    var message: String?
    var storeUrl: String?
    var updateRequired: Bool
    var updateSuggested: Bool

    init(
        minVersion: String? = nil,
        softMinVersion: String? = nil,
        message: String? = nil,
        storeUrl: String? = nil,
        updateRequired: Bool = false,
        updateSuggested: Bool = false
    ) {
        self.minVersion = minVersion
        self.softMinVersion = softMinVersion
        self.message = message
        self.storeUrl = storeUrl
        self.updateRequired = updateRequired
        self.updateSuggested = updateSuggested
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        minVersion = try container.decodeIfPresent(String.self, forKey: .minVersion)
        softMinVersion = try container.decodeIfPresent(String.self, forKey: .softMinVersion)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        storeUrl = try container.decodeIfPresent(String.self, forKey: .storeUrl)
        updateRequired = try container.decodeIfPresent(Bool.self, forKey: .updateRequired) ?? false
        updateSuggested = try container.decodeIfPresent(Bool.self, forKey: .updateSuggested) ?? false
    }
}

struct RemoteConfigResponse: Decodable, Equatable, Sendable {
    var configVersion: Int
    var mode: String
    var unchanged: Bool
    var serverTime: Date
    var freeTier: FreeTierConfig?
    var pro: ProConfig?
    var rewardedUnlocks: RewardedUnlockConfig?
    var paywall: PaywallCopy?
    var ads: AdsConfig?
    var announcements: [AnnouncementItem]?
    var update: UpdatePolicy?
    var applicationId: String?
    var markets: [String]?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        configVersion = try container.decodeIfPresent(Int.self, forKey: .configVersion) ?? 1
        mode = try container.decodeIfPresent(String.self, forKey: .mode) ?? "snapshot"
        unchanged = try container.decodeIfPresent(Bool.self, forKey: .unchanged) ?? false
        serverTime = try container.decodeIfPresent(Date.self, forKey: .serverTime) ?? .now
        freeTier = try container.decodeIfPresent(FreeTierConfig.self, forKey: .freeTier)
        pro = try container.decodeIfPresent(ProConfig.self, forKey: .pro)
        rewardedUnlocks = try container.decodeIfPresent(RewardedUnlockConfig.self, forKey: .rewardedUnlocks)
        paywall = try container.decodeIfPresent(PaywallCopy.self, forKey: .paywall)
        ads = try container.decodeIfPresent(AdsConfig.self, forKey: .ads)
        announcements = try container.decodeIfPresent([AnnouncementItem].self, forKey: .announcements)
        update = try container.decodeIfPresent(UpdatePolicy.self, forKey: .update)
        applicationId = try container.decodeIfPresent(String.self, forKey: .applicationId)
        markets = try container.decodeIfPresent([String].self, forKey: .markets)
    }
}

struct RemoteConfigSnapshot: Codable, Equatable, Sendable {
    var configVersion: Int
    var serverTime: Date
    var freeTier: FreeTierConfig
    var pro: ProConfig
    var rewardedUnlocks: RewardedUnlockConfig
    var paywall: PaywallCopy
    var ads: AdsConfig
    var announcements: [AnnouncementItem]
    var update: UpdatePolicy
    var applicationId: String?
    var markets: [String]

    static let bundled = RemoteConfigSnapshot(
        configVersion: 1,
        serverTime: Date(timeIntervalSince1970: 0),
        freeTier: FreeTierConfig(maxEvents: 2),
        pro: ProConfig(
            entitlement: "pro",
            removesAds: true,
            unlocksAllTemplates: true,
            products: ProProducts(
                monthly: "com.datnuclear.daysleft.monthly",
                yearly: "com.datnuclear.daysleft.yearly",
                lifetime: "com.datnuclear.daysleft.lifetime"
            )
        ),
        rewardedUnlocks: RewardedUnlockConfig(
            largeWidgetDays: 3,
            extraEventSlotDays: 7,
            shareExportDays: 3
        ),
        paywall: PaywallCopy(
            headline: "DaysLeft Pro",
            subhead: "Every theme, no ads, unlimited events.",
            highlightProduct: "yearly",
            showOnLockedTemplate: true,
            showOnEventLimit: true,
            showOnLargeWidget: true,
            showOnShareExport: true,
            features: ["All templates", "No ads", "Unlimited events", "Large widgets"]
        ),
        ads: AdsConfig(masterEnabled: false, placements: []),
        announcements: [],
        update: UpdatePolicy(),
        applicationId: "com.datnuclear.daysleft",
        markets: ["US", "GB"]
    )

    func placement(_ id: String) -> AdPlacement? {
        ads.placement(id: id)
    }

    func activeAnnouncements(at instant: Date) -> [AnnouncementItem] {
        announcements.filter { $0.contains(instant) }
    }
}

extension AccessTier {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension PackKind {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension PresetDateRule {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension TemplateAccess {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tier, forKey: .tier)
        try container.encodeIfPresent(unlockDays, forKey: .unlockDays)
    }
}

extension AdPlacement {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(enabled, forKey: .enabled)
        try container.encode(adUnitId, forKey: .adUnitId)
        try container.encodeIfPresent(capPerSession, forKey: .capPerSession)
        try container.encodeIfPresent(capPerDay, forKey: .capPerDay)
        try container.encode(minIntervalSeconds, forKey: .minIntervalSeconds)
    }
}

extension CatalogResponse {
    init(
        catalogVersion: Int,
        mode: String,
        serverTime: Date,
        templates: [CatalogTemplate],
        collections: [CatalogCollection],
        campaigns: [CatalogCampaign],
        packs: [CatalogPack],
        presets: [CatalogPreset],
        eventCategories: [CatalogCategory],
        removed: RemovedIDs?
    ) {
        self.catalogVersion = catalogVersion
        self.mode = mode
        self.serverTime = serverTime
        self.templates = templates
        self.collections = collections
        self.campaigns = campaigns
        self.packs = packs
        self.presets = presets
        self.eventCategories = eventCategories
        self.removed = removed
    }
}

extension RemoteConfigResponse {
    init(
        configVersion: Int,
        mode: String,
        unchanged: Bool,
        serverTime: Date,
        freeTier: FreeTierConfig?,
        pro: ProConfig?,
        rewardedUnlocks: RewardedUnlockConfig?,
        paywall: PaywallCopy?,
        ads: AdsConfig?,
        announcements: [AnnouncementItem]?,
        update: UpdatePolicy?,
        applicationId: String?,
        markets: [String]?
    ) {
        self.configVersion = configVersion
        self.mode = mode
        self.unchanged = unchanged
        self.serverTime = serverTime
        self.freeTier = freeTier
        self.pro = pro
        self.rewardedUnlocks = rewardedUnlocks
        self.paywall = paywall
        self.ads = ads
        self.announcements = announcements
        self.update = update
        self.applicationId = applicationId
        self.markets = markets
    }
}

extension CatalogPreset {
    init(
        id: String,
        title: String,
        country: String,
        categoryId: String,
        mode: String,
        repeatRule: String,
        dateRule: PresetDateRule,
        month: Int?,
        day: Int?,
        nth: Int?,
        weekday: Int?,
        date: String?,
        sortOrder: Int,
        updatedAt: Date?
    ) {
        self.id = id
        self.title = title
        self.country = country
        self.categoryId = categoryId
        self.mode = mode
        self.repeatRule = repeatRule
        self.dateRule = dateRule
        self.month = month
        self.day = day
        self.nth = nth
        self.weekday = weekday
        self.date = date
        self.sortOrder = sortOrder
        self.updatedAt = updatedAt
    }
}

extension UpdatePolicy {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(minVersion, forKey: .minVersion)
        try container.encodeIfPresent(softMinVersion, forKey: .softMinVersion)
        try container.encodeIfPresent(message, forKey: .message)
        try container.encodeIfPresent(storeUrl, forKey: .storeUrl)
        try container.encode(updateRequired, forKey: .updateRequired)
        try container.encode(updateSuggested, forKey: .updateSuggested)
    }
}

struct SyncMeta: Codable, Equatable, Sendable {
    var catalogETag: String?
    var catalogServerTime: Date?
    var configETag: String?
    var configServerTime: Date?

    static let empty = SyncMeta(
        catalogETag: nil,
        catalogServerTime: nil,
        configETag: nil,
        configServerTime: nil
    )
}

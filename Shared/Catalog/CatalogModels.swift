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

    enum CodingKeys: String, CodingKey {
        case tier, unlockDays
    }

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
    var sortOrder: Int
    var updatedAt: Date?
    var definition: TemplateDefinition
    /// Translations from the catalog, keyed by language code; nil when the template is English only.
    var nameLocalized: [String: String]? = nil
    var descriptionLocalized: [String: String]? = nil

    enum CodingKeys: String, CodingKey {
        case id, name, description, tags, collectionId, access, platforms, minAppVersion, revision, sortOrder, updatedAt, definition
        case nameLocalized, descriptionLocalized
    }

    var displayName: String { ContentLanguage.pick(nameLocalized, fallback: name) }
    var displayDescription: String? { ContentLanguage.pick(descriptionLocalized, fallback: description) }

    var unlockDays: Int { access.unlockDays ?? 3 }

    init(
        id: String,
        name: String,
        description: String?,
        tags: [String],
        collectionId: String?,
        access: TemplateAccess,
        platforms: [String],
        minAppVersion: MinAppVersion?,
        revision: Int,
        sortOrder: Int = 0,
        updatedAt: Date?,
        definition: TemplateDefinition
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.tags = tags
        self.collectionId = collectionId
        self.access = access
        self.platforms = platforms
        self.minAppVersion = minAppVersion
        self.revision = revision
        self.sortOrder = sortOrder
        self.updatedAt = updatedAt
        self.definition = definition
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? id
        description = try container.decodeIfPresent(String.self, forKey: .description)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        collectionId = try container.decodeIfPresent(String.self, forKey: .collectionId)
        access = try container.decodeIfPresent(TemplateAccess.self, forKey: .access) ?? TemplateAccess(tier: .unknown)
        platforms = try container.decodeIfPresent([String].self, forKey: .platforms) ?? []
        minAppVersion = try container.decodeIfPresent(MinAppVersion.self, forKey: .minAppVersion)
        revision = try container.decodeIfPresent(Int.self, forKey: .revision) ?? 0
        sortOrder = try container.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        definition = try container.decodeIfPresent(TemplateDefinition.self, forKey: .definition) ?? .fallback
        nameLocalized = try container.decodeIfPresent([String: String].self, forKey: .nameLocalized)
        descriptionLocalized = try container.decodeIfPresent([String: String].self, forKey: .descriptionLocalized)
    }
}

struct CatalogCollection: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var description: String?
    var sortOrder: Int
    var updatedAt: Date?
    var nameLocalized: [String: String]? = nil
    var descriptionLocalized: [String: String]? = nil

    var displayName: String { ContentLanguage.pick(nameLocalized, fallback: name) }
    var displayDescription: String? { ContentLanguage.pick(descriptionLocalized, fallback: description) }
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
    var actionUrl: String? = nil
    var actionLabel: String? = nil
    var updatedAt: Date?
    var nameLocalized: [String: String]? = nil
    var descriptionLocalized: [String: String]? = nil
    var bannerTextLocalized: [String: String]? = nil
    var actionLabelLocalized: [String: String]? = nil

    var displayName: String { ContentLanguage.pick(nameLocalized, fallback: name) }
    var displayBannerText: String? { ContentLanguage.pick(bannerTextLocalized, fallback: bannerText) }
    var displayActionLabel: String? { ContentLanguage.pick(actionLabelLocalized, fallback: actionLabel) }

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
    var nameLocalized: [String: String]? = nil
    var descriptionLocalized: [String: String]? = nil

    var displayName: String { ContentLanguage.pick(nameLocalized, fallback: name) }
    var displayDescription: String? { ContentLanguage.pick(descriptionLocalized, fallback: description) }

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
    var emoji: String?
    var defaultTemplateId: String?
    var sortOrder: Int
    var updatedAt: Date?
    var titleLocalized: [String: String]? = nil
    /// Every country the preset is offered in. Older servers send only `country`.
    var countries: [String] = []
    /// Dates of a holiday that moves every year (lunar or church calendar), ascending, `yyyy-MM-dd`.
    var dates: [String] = []

    var displayTitle: String { ContentLanguage.pick(titleLocalized, fallback: title) }

    func isOffered(in region: String) -> Bool {
        let code = region.uppercased()
        return country.uppercased() == code || countries.contains { $0.uppercased() == code }
    }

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
        emoji = try container.decodeIfPresent(String.self, forKey: .emoji)
        defaultTemplateId = try container.decodeIfPresent(String.self, forKey: .defaultTemplateId)
        sortOrder = try container.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
        titleLocalized = try container.decodeIfPresent([String: String].self, forKey: .titleLocalized)
        countries = try container.decodeIfPresent([String].self, forKey: .countries) ?? []
        dates = try container.decodeIfPresent([String].self, forKey: .dates) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(titleLocalized, forKey: .titleLocalized)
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
        try container.encodeIfPresent(emoji, forKey: .emoji)
        try container.encodeIfPresent(defaultTemplateId, forKey: .defaultTemplateId)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
        if !countries.isEmpty { try container.encode(countries, forKey: .countries) }
        if !dates.isEmpty { try container.encode(dates, forKey: .dates) }
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, country, categoryId, mode, dateRule, month, day, nth, weekday, date, emoji, defaultTemplateId, sortOrder, updatedAt
        case titleLocalized, countries, dates
        case `repeat` = "repeat"
    }
}

struct CatalogCategory: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var emoji: String? = nil
    var sfSymbol: String? = nil
    var materialIcon: String? = nil
    var sortOrder: Int
    var updatedAt: Date?
    var nameLocalized: [String: String]? = nil

    var displayName: String { ContentLanguage.pick(nameLocalized, fallback: name) }
}

struct RemovedIDs: Decodable, Equatable, Sendable {
    var templates: [String]
    var collections: [String]
    var campaigns: [String]
    var packs: [String]
    var presets: [String]
    var eventCategories: [String]

    enum CodingKeys: String, CodingKey {
        case templates, collections, campaigns, packs, presets, eventCategories
    }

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

    enum CodingKeys: String, CodingKey {
        case catalogVersion, mode, serverTime, templates, collections, campaigns, packs, presets, eventCategories, removed
    }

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
    var headlineLocalized: [String: String]? = nil
    var subheadLocalized: [String: String]? = nil
    var featuresLocalized: [String: [String]]? = nil

    var displayHeadline: String? { ContentLanguage.pick(headlineLocalized, fallback: headline) }
    var displaySubhead: String? { ContentLanguage.pick(subheadLocalized, fallback: subhead) }
    var displayFeatures: [String]? { ContentLanguage.pick(featuresLocalized, fallback: features) }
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

enum AdFormat: String, Codable, Equatable, Sendable {
    case banner = "BANNER"
    case interstitial = "INTERSTITIAL"
    case rewarded = "REWARDED"
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = AdFormat(rawValue: raw.uppercased()) ?? .unknown
    }
}

enum AdUnlockable: String, Codable, Equatable, Sendable {
    case template
    case largeWidget = "large_widget"
    case extraSlot = "extra_slot"
    case shareExport = "share_export"
    case pack
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = AdUnlockable.parse(try container.decode(String.self))
    }

    static func parse(_ raw: String) -> AdUnlockable {
        switch raw.lowercased() {
        case "template": .template
        case "large_widget", "largewidget": .largeWidget
        case "extra_slot", "extraslot": .extraSlot
        case "share_export", "shareexport": .shareExport
        case "pack": .pack
        default: .unknown
        }
    }
}

struct AdPlacement: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var format: AdFormat?
    var unlockable: AdUnlockable?
    var enabled: Bool
    var adUnitId: String
    var capPerSession: Int?
    var capPerDay: Int?
    var minIntervalSeconds: Int

    enum CodingKeys: String, CodingKey {
        case id, format, unlockable, enabled, adUnitId, capPerSession, capPerDay, minIntervalSeconds
    }

    var resolvedFormat: AdFormat {
        if let format, format != .unknown { return format }
        return Self.inferredFormat(id: id)
    }

    var resolvedUnlockable: AdUnlockable? {
        if let unlockable, unlockable != .unknown { return unlockable }
        guard resolvedFormat == .rewarded else { return nil }
        return Self.inferredUnlockable(id: id)
    }

    init(
        id: String,
        enabled: Bool,
        adUnitId: String,
        capPerSession: Int?,
        capPerDay: Int?,
        minIntervalSeconds: Int,
        format: AdFormat? = nil,
        unlockable: AdUnlockable? = nil
    ) {
        self.id = id
        self.format = format
        self.unlockable = unlockable
        self.enabled = enabled
        self.adUnitId = adUnitId
        self.capPerSession = capPerSession
        self.capPerDay = capPerDay
        self.minIntervalSeconds = minIntervalSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        format = try container.decodeIfPresent(AdFormat.self, forKey: .format)
        unlockable = try container.decodeIfPresent(AdUnlockable.self, forKey: .unlockable)
        enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        adUnitId = try container.decodeIfPresent(String.self, forKey: .adUnitId) ?? ""
        capPerSession = try container.decodeIfPresent(Int.self, forKey: .capPerSession)
        capPerDay = try container.decodeIfPresent(Int.self, forKey: .capPerDay)
        minIntervalSeconds = try container.decodeIfPresent(Int.self, forKey: .minIntervalSeconds) ?? 0
    }

    static func inferredFormat(id: String) -> AdFormat {
        let key = id.lowercased()
        if key.hasPrefix("banner") { return .banner }
        if key.hasPrefix("interstitial") { return .interstitial }
        if key.hasPrefix("rewarded") { return .rewarded }
        return .unknown
    }

    static func inferredUnlockable(id: String) -> AdUnlockable? {
        let key = id.lowercased()
        guard key.hasPrefix("rewarded_") else { return nil }
        return AdUnlockable.parse(String(key.dropFirst("rewarded_".count)))
    }
}

struct AdsConfig: Codable, Equatable, Sendable {
    var masterEnabled: Bool
    var placements: [AdPlacement]

    func placement(id: String) -> AdPlacement? {
        placements.first { $0.id == id }
    }

    /// Prefer an explicit format and unlockable. Fall back to the stable id when an older cache has neither.
    func placement(format: AdFormat, unlockable: AdUnlockable? = nil) -> AdPlacement? {
        if let match = placements.first(where: { $0.resolvedFormat == format && (unlockable == nil || $0.resolvedUnlockable == unlockable) }) {
            return match
        }
        return nil
    }

    /// The enabled rewarded placement for an unlock: matched by unlockable first, then by its stable id.
    func enabledRewardedPlacement(id: String, unlockable: AdUnlockable) -> AdPlacement? {
        let rewarded = placements.filter { $0.enabled && $0.resolvedFormat == .rewarded }
        return rewarded.first { $0.resolvedUnlockable == unlockable } ?? rewarded.first { $0.id == id }
    }

    /// True when a rewarded ad can back this unlock: ads are on, an enabled rewarded placement
    /// exists for it, and it has an ad unit. When false the UI offers Pro instead of "Watch ad".
    /// `allowsEmptyUnit` is true only in Debug, where Google's test unit stands in for an empty id.
    func offersRewarded(id: String, unlockable: AdUnlockable, allowsEmptyUnit: Bool) -> Bool {
        guard masterEnabled, let placement = enabledRewardedPlacement(id: id, unlockable: unlockable) else {
            return false
        }
        return allowsEmptyUnit || !placement.adUnitId.isEmpty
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
    var actionUrl: String? = nil
    var actionLabel: String? = nil
    var updatedAt: Date?
    var titleLocalized: [String: String]? = nil
    var bodyLocalized: [String: String]? = nil
    var actionLabelLocalized: [String: String]? = nil

    var displayTitle: String { ContentLanguage.pick(titleLocalized, fallback: title) }
    var displayBody: String { ContentLanguage.pick(bodyLocalized, fallback: body) }
    var displayActionLabel: String? { ContentLanguage.pick(actionLabelLocalized, fallback: actionLabel) }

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
    var messageLocalized: [String: String]? = nil

    var displayMessage: String? { ContentLanguage.pick(messageLocalized, fallback: message) }

    enum CodingKeys: String, CodingKey {
        case minVersion, softMinVersion, message, storeUrl, updateRequired, updateSuggested, messageLocalized
    }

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
        messageLocalized = try container.decodeIfPresent([String: String].self, forKey: .messageLocalized)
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

    enum CodingKeys: String, CodingKey {
        case configVersion, mode, unchanged, serverTime, freeTier, pro, rewardedUnlocks, paywall, ads, announcements, update, applicationId, markets
    }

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

extension CatalogTemplate {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encode(tags, forKey: .tags)
        try container.encodeIfPresent(collectionId, forKey: .collectionId)
        try container.encode(access, forKey: .access)
        try container.encode(platforms, forKey: .platforms)
        try container.encodeIfPresent(minAppVersion, forKey: .minAppVersion)
        try container.encode(revision, forKey: .revision)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
        try container.encode(definition, forKey: .definition)
        try container.encodeIfPresent(nameLocalized, forKey: .nameLocalized)
        try container.encodeIfPresent(descriptionLocalized, forKey: .descriptionLocalized)
    }
}

extension AdFormat {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension AdUnlockable {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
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
        try container.encodeIfPresent(format, forKey: .format)
        try container.encodeIfPresent(unlockable, forKey: .unlockable)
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
        emoji: String? = nil,
        defaultTemplateId: String? = nil,
        sortOrder: Int,
        updatedAt: Date?,
        countries: [String] = [],
        dates: [String] = []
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
        self.emoji = emoji
        self.defaultTemplateId = defaultTemplateId
        self.sortOrder = sortOrder
        self.updatedAt = updatedAt
        self.countries = countries
        self.dates = dates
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
        try container.encodeIfPresent(messageLocalized, forKey: .messageLocalized)
    }
}

struct SyncMeta: Codable, Equatable, Sendable {
    var catalogETag: String?
    var catalogServerTime: Date?
    var configETag: String?
    var configServerTime: Date?
    /// Bumped when the app starts reading new catalog fields; an older value forces one full download.
    var contentVersion: Int? = nil

    /// 2: translated text (`nameLocalized` and similar maps).
    static let currentContentVersion = 2

    var needsFullSync: Bool { contentVersion != Self.currentContentVersion }

    static let empty = SyncMeta(
        catalogETag: nil,
        catalogServerTime: nil,
        configETag: nil,
        configServerTime: nil
    )
}

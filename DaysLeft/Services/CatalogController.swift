import Foundation
import Observation
import WidgetKit

@MainActor
@Observable
final class CatalogController {
    private(set) var catalog: CatalogSnapshot
    private(set) var config: RemoteConfigSnapshot
    private(set) var ledger: RewardLedger
    private(set) var lastSyncError: String?
    private(set) var isSyncing = false

    init() {
        catalog = CatalogStore.shared.catalog()
        config = CatalogStore.shared.config()
        ledger = CatalogStore.shared.ledger()
    }

    func refresh() async {
        guard !isSyncing else { return }
        guard let baseURL = APIEndpoint.baseURL else { return }
        isSyncing = true
        defer { isSyncing = false }
        let api = CatalogAPI(baseURL: baseURL)
        let meta = CatalogDisk.loadMeta()
        var nextMeta = meta
        // A cache written before this build lacks fields it reads (such as translations), so fetch everything once.
        let full = meta.needsFullSync
        var catalogDone = false
        do {
            let catalogResult = try await api.get(
                path: "api/v1/catalog",
                query: APIEndpoint.query(since: full ? nil : meta.catalogServerTime, country: APIEndpoint.deviceCountry),
                etag: full ? nil : meta.catalogETag
            )
            if catalogResult.statusCode == 200 {
                catalogDone = true
                let response = try APIDates.makeDecoder().decode(CatalogResponse.self, from: catalogResult.data)
                let merged = CatalogMerge.apply(current: catalog, response: response)
                catalog = merged
                nextMeta.catalogETag = catalogResult.etag ?? nextMeta.catalogETag
                nextMeta.catalogServerTime = response.serverTime
                CatalogStore.shared.save(catalog: merged, meta: nextMeta)
                await cacheImages(in: merged)
            } else if catalogResult.statusCode != 304 {
                lastSyncError = String(localized: "Themes could not be updated.")
            }
        } catch {
            lastSyncError = String(localized: "Themes could not be updated.")
        }

        do {
            let configResult = try await api.get(
                path: "api/v1/config",
                query: APIEndpoint.query(since: full ? nil : meta.configServerTime, country: nil),
                etag: full ? nil : meta.configETag
            )
            if configResult.statusCode == 200 {
                if full && catalogDone {
                    nextMeta.contentVersion = SyncMeta.currentContentVersion
                }
                let response = try APIDates.makeDecoder().decode(RemoteConfigResponse.self, from: configResult.data)
                let merged = CatalogMerge.apply(current: config, response: response)
                config = merged
                nextMeta.configETag = configResult.etag ?? nextMeta.configETag
                nextMeta.configServerTime = response.serverTime
                CatalogStore.shared.save(config: merged, meta: nextMeta)
            } else if configResult.statusCode != 304 {
                lastSyncError = String(localized: "Settings could not be updated.")
            }
        } catch {
            lastSyncError = String(localized: "Settings could not be updated.")
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func decision(id: String, isPro: Bool, now: Date = .now) -> AccessDecision {
        AccessPolicy.resolve(
            themeID: id,
            catalog: catalog,
            isPro: isPro,
            ledger: ledger,
            now: now,
            appVersion: AppVersion.current
        )
    }

    func theme(id: String, isPro: Bool, now: Date = .now) -> Theme {
        Theme(template: decision(id: id, isPro: isPro, now: now).template)
    }

    func eventLimit(isPro: Bool, now: Date = .now) -> Int {
        if isPro { return .max }
        let extra = ledger.extraSlotActive(now: now) ? 1 : 0
        return max(config.freeTier.maxEvents, 0) + extra
    }

    func canCreateEvent(existingCount: Int, isPro: Bool) -> Bool {
        FreeTier.canCreateEvent(existingCount: existingCount, isPro: isPro, limit: eventLimit(isPro: isPro))
    }

    func canUseLargeWidget(isPro: Bool, now: Date = .now) -> Bool {
        FreeTier.canUseLargeWidget(isPro: isPro, rewarded: ledger.largeWidgetActive(now: now))
    }

    func shareIsClean(isPro: Bool, now: Date = .now) -> Bool {
        isPro || ledger.shareExportActive(now: now)
    }

    func grant(_ offer: RewardOffer, now: Date = .now) {
        switch offer.kind {
        case .template(let id):
            ledger.grantTemplate(id: id, days: offer.days, now: now)
        case .largeWidget:
            ledger.grantLargeWidget(days: offer.days, now: now)
        case .extraSlot:
            ledger.grantExtraSlot(days: offer.days, now: now)
        case .shareExport:
            ledger.grantShareExport(days: offer.days, now: now)
        case .pack(let id):
            ledger.grantPack(id: id, days: offer.days, now: now)
        }
        CatalogStore.shared.saveLedger(ledger)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// True when a rewarded ad can back this offer. When false, show Pro and open the paywall instead.
    func offersRewarded(_ offer: RewardOffer, isPro: Bool) -> Bool {
        AdCenter.shared.offersRewarded(offer, config: config, isPro: isPro)
    }

    /// The offer when an ad can back it, otherwise nil so the caller opens the paywall.
    func availableOffer(_ offer: RewardOffer, isPro: Bool) -> RewardOffer? {
        offersRewarded(offer, isPro: isPro) ? offer : nil
    }

    func templateOffer(_ template: CatalogTemplate) -> RewardOffer {
        RewardOffer(
            kind: .template(template.id),
            unlockable: .template,
            placementID: "rewarded_template",
            title: template.displayName,
            message: String(localized: "reward.theme", defaultValue: "Watch a short ad to use this theme for \(template.unlockDays) days."),
            days: template.unlockDays
        )
    }

    func largeWidgetOffer() -> RewardOffer {
        let days = config.rewardedUnlocks.largeWidgetDays
        return RewardOffer(
            kind: .largeWidget,
            unlockable: .largeWidget,
            placementID: "rewarded_large_widget",
            title: String(localized: "Large widget"),
            message: String(localized: "reward.largeWidget", defaultValue: "Watch a short ad to unlock the large widget for \(days) days."),
            days: days
        )
    }

    func extraSlotOffer() -> RewardOffer {
        let days = config.rewardedUnlocks.extraEventSlotDays
        return RewardOffer(
            kind: .extraSlot,
            unlockable: .extraSlot,
            placementID: "rewarded_extra_slot",
            title: String(localized: "One more event"),
            message: String(localized: "reward.extraEvent", defaultValue: "Watch a short ad to add one more event for \(days) days."),
            days: days
        )
    }

    func shareOffer() -> RewardOffer {
        let days = config.rewardedUnlocks.shareExportDays
        return RewardOffer(
            kind: .shareExport,
            unlockable: .shareExport,
            placementID: "rewarded_share_export",
            title: String(localized: "Clean share"),
            message: String(localized: "reward.cleanShare", defaultValue: "Watch a short ad for a watermark-free image for \(days) days."),
            days: days
        )
    }

    func visibleTemplates() -> [CatalogTemplate] {
        AccessPolicy.visibleTemplates(catalog, appVersion: AppVersion.current)
    }

    /// Presets offered in the device's region that still have a date to count down to.
    func presetsForDevice(now: Date = .now) -> [CatalogPreset] {
        let country = APIEndpoint.deviceCountry
        return CatalogOrder.presets(
            catalog.presets.filter { preset in
                (country.map { preset.isOffered(in: $0) } ?? true)
                    && PresetSchedule.nextDate(preset: preset, now: now, calendar: .current) != nil
            }
        )
    }

    func activeCampaigns(now: Date = .now) -> [CatalogCampaign] {
        catalog.activeCampaigns(at: now)
    }

    func activeAnnouncements(now: Date = .now) -> [AnnouncementItem] {
        config.activeAnnouncements(at: now).filter { item in
            !item.dismissible || !CatalogDisk.dismissedAnnouncementIDs().contains(item.id)
        }
    }

    func dismissAnnouncement(_ id: String) {
        CatalogDisk.dismissAnnouncement(id)
    }

    private func cacheImages(in snapshot: CatalogSnapshot) async {
        var urls: [String] = []
        for template in snapshot.templates {
            if let url = template.definition.backgroundImage?.url { urls.append(url) }
        }
        for campaign in snapshot.campaigns {
            if let url = campaign.bannerImageUrl { urls.append(url) }
        }
        for pack in snapshot.packs {
            if let url = pack.coverImageUrl { urls.append(url) }
            for item in pack.items {
                if let url = item.imageUrl { urls.append(url) }
            }
        }
        for announcement in config.announcements {
            if let url = announcement.imageUrl { urls.append(url) }
        }
        for url in Set(urls) where RemoteImageStore.fileURL(for: url) == nil {
            await downloadImage(url)
        }
    }

    private func downloadImage(_ remote: String) async {
        guard let url = URL(string: remote) else { return }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
            let stored = ImageCompressor.jpegData(from: data) ?? data
            RemoteImageStore.store(stored, for: remote)
        } catch {
            return
        }
    }
}

struct RewardOffer: Identifiable, Equatable {
    enum Kind: Equatable {
        case template(String)
        case largeWidget
        case extraSlot
        case shareExport
        case pack(String)
    }

    var kind: Kind
    var unlockable: AdUnlockable
    var placementID: String
    var title: String
    var message: String
    var days: Int

    var id: String {
        switch kind {
        case .template(let id): "template-\(id)"
        case .largeWidget: "large-widget"
        case .extraSlot: "extra-slot"
        case .shareExport: "share-export"
        case .pack(let id): "pack-\(id)"
        }
    }
}

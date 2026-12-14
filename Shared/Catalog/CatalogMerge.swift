import Foundation

enum CatalogMerge {
    /// Snapshot responses replace the cache. Delta responses delete `removed` ids first, then upsert by id.
    static func apply(current: CatalogSnapshot?, response: CatalogResponse) -> CatalogSnapshot {
        let incoming = snapshot(from: response)
        guard response.mode == "delta", let current else {
            return sanitize(incoming)
        }
        var merged = current
        let removed = response.removed ?? .empty
        merged.templates.removeAll { removed.templates.contains($0.id) }
        merged.collections.removeAll { removed.collections.contains($0.id) }
        merged.campaigns.removeAll { removed.campaigns.contains($0.id) }
        merged.packs.removeAll { removed.packs.contains($0.id) }
        merged.presets.removeAll { removed.presets.contains($0.id) }
        merged.categories.removeAll { removed.eventCategories.contains($0.id) }

        merged.templates = upsert(merged.templates, incoming.templates)
        merged.collections = upsert(merged.collections, incoming.collections)
        merged.campaigns = upsert(merged.campaigns, incoming.campaigns)
        merged.packs = upsert(merged.packs, incoming.packs)
        merged.presets = upsert(merged.presets, incoming.presets)
        merged.categories = upsert(merged.categories, incoming.categories)
        merged.serverTime = response.serverTime
        merged.catalogVersion = response.catalogVersion
        return sanitize(merged)
    }

    static func apply(current: RemoteConfigSnapshot, response: RemoteConfigResponse) -> RemoteConfigSnapshot {
        guard !response.unchanged,
              let freeTier = response.freeTier,
              let pro = response.pro,
              let rewarded = response.rewardedUnlocks,
              let ads = response.ads,
              let update = response.update
        else {
            var kept = current
            kept.serverTime = response.serverTime
            return kept
        }
        return RemoteConfigSnapshot(
            configVersion: response.configVersion,
            serverTime: response.serverTime,
            freeTier: freeTier,
            pro: pro,
            rewardedUnlocks: rewarded,
            paywall: response.paywall ?? current.paywall,
            ads: ads,
            announcements: response.announcements ?? [],
            update: update,
            applicationId: response.applicationId,
            markets: response.markets ?? current.markets
        )
    }

    static func snapshot(from response: CatalogResponse) -> CatalogSnapshot {
        CatalogSnapshot(
            catalogVersion: response.catalogVersion,
            serverTime: response.serverTime,
            templates: response.templates,
            collections: response.collections,
            campaigns: response.campaigns,
            packs: response.packs,
            presets: response.presets,
            categories: response.eventCategories
        )
    }

    /// Drop campaign links that point at templates or packs the device does not have.
    static func sanitize(_ snapshot: CatalogSnapshot) -> CatalogSnapshot {
        var copy = snapshot
        let templateIDs = Set(copy.templates.map(\.id))
        let packIDs = Set(copy.packs.map(\.id))
        copy.campaigns = copy.campaigns.map { campaign in
            var item = campaign
            item.templateIds = campaign.templateIds.filter { templateIDs.contains($0) }
            item.packIds = campaign.packIds.filter { packIDs.contains($0) }
            return item
        }
        copy.templates = CatalogOrder.templates(copy.templates)
        copy.collections = CatalogOrder.collections(copy.collections)
        copy.categories = CatalogOrder.categories(copy.categories)
        copy.presets = CatalogOrder.presets(copy.presets)
        return copy
    }

    private static func upsert<T: Identifiable>(_ current: [T], _ incoming: [T]) -> [T] where T.ID == String {
        var byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
        for item in incoming {
            byID[item.id] = item
        }
        return current.map(\.id).filter { byID[$0] != nil }.map { byID[$0]! } + incoming.filter { id in
            !current.contains { $0.id == id.id }
        }
    }
}

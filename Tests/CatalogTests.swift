import Foundation
import Testing

struct CatalogTests {
    private let calendar = TestCalendars.newYork()

    @Test func bundledCatalogHasTwentyTemplates() throws {
        let snapshot = BundledCatalog.snapshot()
        #expect(snapshot.templates.count == 20)
        let ids = Set(snapshot.templates.map(\.id))
        #expect(ids.contains("minimal-light"))
        #expect(ids.contains("blush-hour"))
        #expect(ids.contains("kodak"))
        #expect(snapshot.collections.map(\.name).contains("Together"))
        #expect(snapshot.collections.map(\.name).contains("Milestones"))
        let blush = try #require(snapshot.template(id: "blush-hour"))
        #expect(blush.access.tier == .rewarded)
        #expect(blush.unlockDays == 5)
        #expect(blush.definition.resolvedLayout == .sunset)
        #expect(blush.definition.typography.label.uppercased)
    }

    @Test func uppercaseKeyDecodesAndUnknownLayoutFallsBack() throws {
        let json = """
        {"schemaVersion":1,"layout":"orbit","colors":{"background":"#111111","foreground":"#EEEEEE","accent":"#39FFD0","muted":"#888888"},"typography":{"title":{"fontFamily":"system","weight":"medium","sizeScale":1,"uppercase":true},"value":{"fontFamily":"rounded","weight":"bold","sizeScale":1},"label":{"fontFamily":"mono","weight":"medium","sizeScale":1}},"chrome":{"cornerRadius":8,"padding":12,"alignment":"center","progressStyle":"ring","shadow":"none","borderWidth":0,"showWatermark":false}}
        """.data(using: .utf8)!
        let definition = try APIDates.makeDecoder().decode(TemplateDefinition.self, from: json)
        #expect(definition.layout == .unknown)
        #expect(definition.resolvedLayout == .minimal)
        #expect(definition.colors.accent == "#39FFD0")
        #expect(definition.typography.title.uppercased)
        #expect(definition.chrome.progressStyle == .ring)
    }

    @Test func newerSchemaUsesSafeMinimalTheme() throws {
        let json = """
        {"schemaVersion":2,"layout":"neon","colors":{"background":"#000000","foreground":"#FF00FF","accent":"#00FF00","muted":"#111111"},"typography":{"title":{"fontFamily":"system","weight":"medium","sizeScale":1},"value":{"fontFamily":"rounded","weight":"bold","sizeScale":1},"label":{"fontFamily":"system","weight":"medium","sizeScale":1}},"chrome":{"cornerRadius":1,"padding":1,"alignment":"leading","progressStyle":"none","shadow":"none","borderWidth":0,"showWatermark":true}}
        """.data(using: .utf8)!
        let definition = try APIDates.makeDecoder().decode(TemplateDefinition.self, from: json)
        #expect(definition.schemaVersion == 2)
        #expect(definition.resolvedLayout == .minimal)
        #expect(definition.colors.foreground == TemplateColors.fallback.foreground)
        #expect(definition.chrome.showWatermark == false)
    }

    @Test func deltaRemovesThenUpsertsAndDropsDanglingLinks() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        var current = BundledCatalog.snapshot()
        current.campaigns = [
            CatalogCampaign(
                id: "spring",
                name: "Spring",
                description: nil,
                bannerText: "Hello",
                bannerImageUrl: nil,
                startsAt: now,
                endsAt: now.addingTimeInterval(86_400),
                templateIds: ["sunset", "missing-theme"],
                packIds: ["missing-pack"],
                updatedAt: now
            )
        ]
        let updated = template("sunset", name: "Sunset Gold", tier: .free)
        let response = CatalogResponse(
            catalogVersion: 1,
            mode: "delta",
            serverTime: now.addingTimeInterval(10),
            templates: [updated],
            collections: [],
            campaigns: [],
            packs: [],
            presets: [],
            eventCategories: [],
            removed: RemovedIDs(templates: ["neon"])
        )
        let merged = CatalogMerge.apply(current: current, response: response)
        #expect(merged.template(id: "neon") == nil)
        #expect(merged.template(id: "sunset")?.name == "Sunset Gold")
        #expect(merged.template(id: "minimal-light") != nil)
        #expect(merged.campaigns.first?.templateIds == ["sunset"])
        #expect(merged.campaigns.first?.packIds.isEmpty == true)
    }

    @Test func snapshotReplacesTheCache() {
        let response = CatalogResponse(
            catalogVersion: 1,
            mode: "snapshot",
            serverTime: Date(timeIntervalSince1970: 10),
            templates: [template("only", name: "Only", tier: .free)],
            collections: [],
            campaigns: [],
            packs: [],
            presets: [],
            eventCategories: [],
            removed: nil
        )
        let merged = CatalogMerge.apply(current: BundledCatalog.snapshot(), response: response)
        #expect(merged.templates.map(\.id) == ["only"])
    }

    @Test func unchangedConfigKeepsTheCache() {
        let response = RemoteConfigResponse(
            configVersion: 1,
            mode: "delta",
            unchanged: true,
            serverTime: Date(timeIntervalSince1970: 50),
            freeTier: nil,
            pro: nil,
            rewardedUnlocks: nil,
            paywall: nil,
            ads: nil,
            announcements: nil,
            update: nil,
            applicationId: nil,
            markets: nil
        )
        let merged = CatalogMerge.apply(current: .bundled, response: response)
        #expect(merged.freeTier.maxEvents == 2)
        #expect(merged.serverTime == Date(timeIntervalSince1970: 50))
    }

    @Test func rewardedTemplateExpiresBackToFree() {
        let catalog = BundledCatalog.snapshot()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var ledger = RewardLedger.empty
        ledger.grantTemplate(id: "blush-hour", days: 5, now: now.addingTimeInterval(-6 * 86_400))
        let expired = AccessPolicy.resolve(
            themeID: "blush-hour",
            catalog: catalog,
            isPro: false,
            ledger: ledger,
            now: now,
            appVersion: "1.0.0"
        )
        #expect(expired.fellBack)
        #expect(expired.block == .expired)
        #expect(expired.template.id == "minimal-light")

        ledger.grantTemplate(id: "blush-hour", days: 5, now: now)
        let active = AccessPolicy.resolve(
            themeID: "blush-hour",
            catalog: catalog,
            isPro: false,
            ledger: ledger,
            now: now,
            appVersion: "1.0.0"
        )
        #expect(active.fellBack == false)
        #expect(active.template.id == "blush-hour")

        let pro = AccessPolicy.resolve(
            themeID: "kodak",
            catalog: catalog,
            isPro: true,
            ledger: .empty,
            now: now,
            appVersion: "1.0.0"
        )
        #expect(pro.template.id == "kodak")
        let locked = AccessPolicy.resolve(
            themeID: "kodak",
            catalog: catalog,
            isPro: false,
            ledger: .empty,
            now: now,
            appVersion: "1.0.0"
        )
        #expect(locked.block == .needsPro)
        #expect(locked.template.access.tier == .free)
    }

    @Test func adCapsBlockASecondInterstitial() {
        let placement = AdPlacement(
            id: "interstitial_after_save",
            enabled: true,
            adUnitId: "test",
            capPerSession: 1,
            capPerDay: 4,
            minIntervalSeconds: 120
        )
        let now = TestCalendars.date(2026, 6, 1, 12, 0, calendar: calendar)
        #expect(AdFrequency.allows(placement: placement, log: .empty, now: now, calendar: calendar))
        let once = AdFrequency.record(log: .empty, now: now, calendar: calendar)
        #expect(AdFrequency.allows(placement: placement, log: once, now: now.addingTimeInterval(30), calendar: calendar) == false)
        var nextSession = once
        nextSession.sessionCount = 0
        #expect(AdFrequency.allows(placement: placement, log: nextSession, now: now.addingTimeInterval(30), calendar: calendar) == false)
        #expect(AdFrequency.allows(placement: placement, log: nextSession, now: now.addingTimeInterval(121), calendar: calendar))
        var off = placement
        off.enabled = false
        #expect(AdFrequency.allows(placement: off, log: .empty, now: now, calendar: calendar) == false)
    }

    @Test func presetDatesCoverAnnualLeapDayAndNthWeekday() {
        let thanksgiving = CatalogPreset(
            id: "us-thanksgiving",
            title: "Thanksgiving",
            country: "US",
            categoryId: "holiday",
            mode: "countdown",
            repeatRule: "yearly",
            dateRule: .nthWeekday,
            month: 11,
            day: nil,
            nth: 4,
            weekday: 4,
            date: nil,
            sortOrder: 1,
            updatedAt: nil
        )
        let before = TestCalendars.date(2026, 1, 2, calendar: calendar)
        let found = PresetSchedule.nextDate(preset: thanksgiving, now: before, calendar: calendar)
        let expected = TestCalendars.date(2026, 11, 26, calendar: calendar)
        #expect(found == expected)

        let leap = CatalogPreset(
            id: "leap",
            title: "Leap",
            country: "US",
            categoryId: "personal",
            mode: "countdown",
            repeatRule: "yearly",
            dateRule: .fixedAnnual,
            month: 2,
            day: 29,
            nth: nil,
            weekday: nil,
            date: nil,
            sortOrder: 1,
            updatedAt: nil
        )
        let landed = PresetSchedule.nextDate(preset: leap, now: TestCalendars.date(2026, 3, 1, calendar: calendar), calendar: calendar)
        #expect(landed == TestCalendars.date(2027, 2, 28, calendar: calendar))
    }

    @Test func semverFloors() {
        #expect(Semver.satisfies("1.2.0", minimum: "1.2"))
        #expect(Semver.satisfies("1.1.9", minimum: "1.2.0") == false)
        #expect(Semver.satisfies("1.0.0", minimum: nil))
    }

    private func template(_ id: String, name: String, tier: AccessTier) -> CatalogTemplate {
        CatalogTemplate(
            id: id,
            name: name,
            description: nil,
            tags: [],
            collectionId: nil,
            access: TemplateAccess(tier: tier, unlockDays: tier == .rewarded ? 3 : nil),
            platforms: ["ios"],
            minAppVersion: nil,
            revision: 2,
            updatedAt: Date(timeIntervalSince1970: 20),
            definition: .fallback
        )
    }
}

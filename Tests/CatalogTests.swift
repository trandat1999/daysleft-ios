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
        #expect(snapshot.template(id: "sunset")?.sortOrder == 30)
        let birthday = try #require(snapshot.categories.first { $0.id == "birthday" })
        #expect(birthday.emoji == "🎂")
        #expect(birthday.sfSymbol == "birthday.cake")
        #expect(CategoryDisplay.symbol(for: birthday) == "birthday.cake")
        let thanksgiving = try #require(snapshot.presets.first { $0.id == "us-thanksgiving" })
        #expect(thanksgiving.defaultTemplateId == "linen")
        #expect(thanksgiving.emoji == "🦃")
        #expect(PresetTheme.id(preset: thanksgiving, catalog: snapshot, fallback: "sunset") == "linen")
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

    @Test func dateListPicksTheNextListedDateAndEndsWhenTheListRunsOut() throws {
        let calendar = TestCalendars.utc()
        let json = """
        {"id":"lunar-new-year","title":"Lunar New Year","country":"VN","countries":["VN","SG"],
         "repeat":"none","dateRule":"fixedDate","date":"2027-02-06",
         "dates":["2027-02-06","2028-01-26"],"sortOrder":206}
        """
        let tet = try JSONDecoder().decode(CatalogPreset.self, from: Data(json.utf8))
        #expect(tet.isOffered(in: "sg"))
        #expect(!tet.isOffered(in: "US"))
        // The list wins over the single fixed date older apps use.
        #expect(PresetSchedule.nextDate(preset: tet, now: TestCalendars.date(2027, 2, 6, calendar: calendar), calendar: calendar)
            == TestCalendars.date(2027, 2, 6, calendar: calendar))
        #expect(PresetSchedule.nextDate(preset: tet, now: TestCalendars.date(2027, 2, 7, calendar: calendar), calendar: calendar)
            == TestCalendars.date(2028, 1, 26, calendar: calendar))
        #expect(PresetSchedule.nextDate(preset: tet, now: TestCalendars.date(2028, 1, 27, calendar: calendar), calendar: calendar) == nil)

        // Countries and dates survive the disk cache.
        let again = try JSONDecoder().decode(CatalogPreset.self, from: JSONEncoder().encode(tet))
        #expect(again == tet)
    }

    @Test func sortOrderThenNameIgnoresArrayPosition() {
        var amy = template("amy", name: "Amy", tier: .free)
        var zed = template("zed", name: "Zed", tier: .free)
        var first = template("first", name: "First", tier: .free)
        amy.sortOrder = 5
        zed.sortOrder = 5
        first.sortOrder = 1
        let response = CatalogResponse(
            catalogVersion: 1,
            mode: "snapshot",
            serverTime: Date(timeIntervalSince1970: 10),
            templates: [zed, amy, first],
            collections: [],
            campaigns: [],
            packs: [],
            presets: [],
            eventCategories: [],
            removed: nil
        )
        let merged = CatalogMerge.apply(current: nil, response: response)
        #expect(merged.templates.map(\.id) == ["first", "amy", "zed"])
    }

    @Test func placementFormatWinsAndMissingFormatUsesTheId() {
        let legacy = AdPlacement(
            id: "rewarded_extra_slot",
            enabled: true,
            adUnitId: "unit",
            capPerSession: nil,
            capPerDay: nil,
            minIntervalSeconds: 0
        )
        #expect(legacy.resolvedFormat == .rewarded)
        #expect(legacy.resolvedUnlockable == .extraSlot)
        let renamed = AdPlacement(
            id: "watch_to_unlock",
            enabled: true,
            adUnitId: "unit",
            capPerSession: nil,
            capPerDay: nil,
            minIntervalSeconds: 0,
            format: .rewarded,
            unlockable: .template
        )
        let ads = AdsConfig(masterEnabled: true, placements: [legacy, renamed])
        #expect(ads.placement(format: .rewarded, unlockable: .template)?.id == "watch_to_unlock")
        #expect(ads.placement(format: .rewarded, unlockable: .extraSlot)?.id == "rewarded_extra_slot")
        #expect(ads.placement(format: .banner) == nil)
    }

    @Test func rewardedOfferNeedsAnEnabledPlacementWithAUnit() {
        func placement(_ id: String, enabled: Bool = true, unit: String = "unit", unlockable: AdUnlockable? = nil) -> AdPlacement {
            AdPlacement(
                id: id,
                enabled: enabled,
                adUnitId: unit,
                capPerSession: nil,
                capPerDay: nil,
                minIntervalSeconds: 0,
                format: .rewarded,
                unlockable: unlockable
            )
        }
        let on = AdsConfig(masterEnabled: true, placements: [placement("rewarded_template")])
        #expect(on.offersRewarded(id: "rewarded_template", unlockable: .template, allowsEmptyUnit: false))
        #expect(!on.offersRewarded(id: "rewarded_share_export", unlockable: .shareExport, allowsEmptyUnit: false))

        let masterOff = AdsConfig(masterEnabled: false, placements: [placement("rewarded_template")])
        #expect(!masterOff.offersRewarded(id: "rewarded_template", unlockable: .template, allowsEmptyUnit: true))

        let placementOff = AdsConfig(masterEnabled: true, placements: [placement("rewarded_template", enabled: false)])
        #expect(!placementOff.offersRewarded(id: "rewarded_template", unlockable: .template, allowsEmptyUnit: true))

        let noUnit = AdsConfig(masterEnabled: true, placements: [placement("rewarded_template", unit: "")])
        #expect(!noUnit.offersRewarded(id: "rewarded_template", unlockable: .template, allowsEmptyUnit: false))
        #expect(noUnit.offersRewarded(id: "rewarded_template", unlockable: .template, allowsEmptyUnit: true))

        // A disabled typed placement must not hide an enabled one for the same unlock.
        let mixed = AdsConfig(masterEnabled: true, placements: [
            placement("old_slot", enabled: false, unlockable: .extraSlot),
            placement("rewarded_extra_slot"),
        ])
        #expect(mixed.enabledRewardedPlacement(id: "rewarded_extra_slot", unlockable: .extraSlot)?.id == "rewarded_extra_slot")
        #expect(mixed.offersRewarded(id: "rewarded_extra_slot", unlockable: .extraSlot, allowsEmptyUnit: false))
    }

    @Test func unknownPresetThemeIsIgnored() throws {
        let catalog = BundledCatalog.snapshot()
        var preset = try #require(catalog.presets.first)
        preset.defaultTemplateId = "not-a-theme"
        #expect(PresetTheme.id(preset: preset, catalog: catalog, fallback: "sunset") == "sunset")
    }

    @Test func lockedPresetThemeFallsBack() throws {
        let catalog = BundledCatalog.snapshot()
        let preset = try #require(catalog.presets.first { $0.defaultTemplateId != nil && catalog.template(id: $0.defaultTemplateId!) != nil })
        #expect(PresetTheme.id(preset: preset, catalog: catalog, fallback: "sunset", canUse: { _ in false }) == "sunset")
        #expect(PresetTheme.id(preset: preset, catalog: catalog, fallback: "sunset") == preset.defaultTemplateId)
    }

    @Test func actionLinksAcceptHttpsAndTheAppScheme() {
        #expect(CatalogAction.parse("javascript:alert(1)") == nil)
        #expect(CatalogAction.parse("http://example.com/holiday") == nil)
        guard case .web(let page) = CatalogAction.parse("https://example.com/holiday") else {
            Issue.record("Expected an https link")
            return
        }
        #expect(page.host == "example.com")
        #expect(DaysLeftLink.parse(URL(string: "daysleft://templates/midnight")!) == .theme("midnight"))
        #expect(DaysLeftLink.parse(URL(string: "daysleft://paywall")!) == .paywall)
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

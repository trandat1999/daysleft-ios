import Foundation

struct AccessDecision: Equatable {
    var template: CatalogTemplate
    var fellBack: Bool
    var block: Block?

    enum Block: Equatable {
        case needsPro
        case needsReward
        case expired
        case missing
        case unsupportedVersion
    }

    var allowsSelection: Bool { !fellBack }
}

enum AccessPolicy {
    static let preferredFreeIDs = ["minimal-light", "sunset", "minimal-dark"]

    static func resolve(
        themeID: String,
        catalog: CatalogSnapshot,
        isPro: Bool,
        ledger: RewardLedger,
        now: Date,
        appVersion: String
    ) -> AccessDecision {
        guard let template = catalog.template(id: themeID) else {
            return AccessDecision(
                template: freeFallback(in: catalog),
                fellBack: true,
                block: .missing
            )
        }
        if !supports(template, appVersion: appVersion) {
            return AccessDecision(
                template: freeFallback(in: catalog, avoiding: template.id),
                fellBack: true,
                block: .unsupportedVersion
            )
        }
        switch availability(of: template, isPro: isPro, ledger: ledger, now: now) {
        case .open:
            return AccessDecision(template: template, fellBack: false, block: nil)
        case .needsPro:
            return AccessDecision(
                template: freeFallback(in: catalog, avoiding: template.id),
                fellBack: true,
                block: .needsPro
            )
        case .needsReward:
            let hadUnlock = ledger.templates[template.id] != nil
            return AccessDecision(
                template: freeFallback(in: catalog, avoiding: template.id),
                fellBack: true,
                block: hadUnlock ? .expired : .needsReward
            )
        }
    }

    static func canSelect(
        _ template: CatalogTemplate,
        isPro: Bool,
        ledger: RewardLedger,
        now: Date,
        appVersion: String
    ) -> Bool {
        supports(template, appVersion: appVersion)
            && availability(of: template, isPro: isPro, ledger: ledger, now: now) == .open
    }

    static func visibleTemplates(_ catalog: CatalogSnapshot, appVersion: String) -> [CatalogTemplate] {
        CatalogOrder.templates(catalog.templates).filter { supports($0, appVersion: appVersion) && platformOK($0.platforms) }
    }

    private enum Availability {
        case open
        case needsPro
        case needsReward
    }

    private static func availability(
        of template: CatalogTemplate,
        isPro: Bool,
        ledger: RewardLedger,
        now: Date
    ) -> Availability {
        if isPro { return .open }
        switch template.access.tier {
        case .free:
            return .open
        case .rewarded:
            return ledger.templateExpiry(id: template.id, now: now) == nil ? .needsReward : .open
        case .pro, .unknown:
            return .needsPro
        }
    }

    static func freeFallback(in catalog: CatalogSnapshot, avoiding: String? = nil) -> CatalogTemplate {
        let free = catalog.templates.filter {
            $0.access.tier == .free && $0.id != avoiding && $0.definition.schemaVersion == TemplateDefinition.supportedSchema
        }
        for id in preferredFreeIDs {
            if let match = free.first(where: { $0.id == id }) {
                return match
            }
        }
        if let any = free.first {
            return any
        }
        if let bundled = BundledCatalog.snapshot().template(id: "minimal-light") {
            return bundled
        }
        return catalog.templates.first ?? placeholder
    }

    private static func supports(_ template: CatalogTemplate, appVersion: String) -> Bool {
        Semver.satisfies(appVersion, minimum: template.minAppVersion?.ios)
    }

    private static func platformOK(_ platforms: [String]) -> Bool {
        platforms.isEmpty || platforms.contains("ios")
    }

    private static let placeholder = CatalogTemplate(
        id: "minimal-light",
        name: "Minimal Light",
        description: nil,
        tags: [],
        collectionId: nil,
        access: TemplateAccess(tier: .free),
        platforms: ["ios"],
        minAppVersion: nil,
        revision: 1,
        updatedAt: nil,
        definition: .fallback
    )
}

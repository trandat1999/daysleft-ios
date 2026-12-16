import SwiftUI

struct ThemeGalleryView: View {
    @Binding var selection: String
    var onNeedPro: () -> Void = {}
    @Environment(CatalogController.self) private var catalog
    @Environment(PurchaseManager.self) private var purchases
    @Environment(AdCenter.self) private var ads
    @State private var reward: RewardOffer?

    private var sections: [ThemeSection] {
        let templates = catalog.visibleTemplates()
        let collections = CatalogOrder.collections(catalog.catalog.collections)
        var used = Set<String>()
        var result: [ThemeSection] = collections.compactMap { collection in
            let items = templates.filter { $0.collectionId == collection.id }
            guard !items.isEmpty else { return nil }
            items.forEach { used.insert($0.id) }
            return ThemeSection(id: collection.id, title: collection.displayName, subtitle: collection.displayDescription, templates: items)
        }
        let extras = templates.filter { !used.contains($0.id) }
        if !extras.isEmpty {
            result.append(ThemeSection(id: "more", title: String(localized: "More"), subtitle: nil, templates: extras))
        }
        return result
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(section.title)
                            .font(.title3.weight(.semibold))
                        if let subtitle = section.subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 12) {
                            ForEach(section.templates) { template in
                                cell(template)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .padding(20)
        }
        .background(AppColors.canvas)
        .navigationTitle("Themes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $reward) { offer in
            RewardPromptView(offer: offer) { granted in
                if granted, case .template(let id) = offer.kind {
                    selection = id
                }
            }
            .environment(catalog)
            .environment(purchases)
            .environment(ads)
        }
    }

    private func cell(_ template: CatalogTemplate) -> some View {
        let theme = Theme(template: template)
        let decision = catalog.decision(id: template.id, isPro: purchases.isPro)
        let expiry = catalog.ledger.templateExpiry(id: template.id, now: .now)
        let selected = selection == template.id
        let adOffered = template.access.tier == .rewarded
            && catalog.offersRewarded(catalog.templateOffer(template), isPro: purchases.isPro)
        let sample = EventSnapshot(
            id: UUID(),
            title: String(localized: "See you again"),
            targetDate: Calendar.current.date(byAdding: .day, value: 24, to: .now) ?? .now,
            mode: .countdown,
            category: .love,
            emoji: "💌",
            themeID: template.id
        )
        return Button {
            choose(template, decision: decision)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                CountdownView(snapshot: sample, theme: theme, layout: .small)
                    .frame(height: 132)
                    .frame(maxWidth: .infinity)
                    .background(ThemeBackdrop(theme: theme, imageData: nil))
                    .themeChrome(theme, shadowed: false)
                    .overlay(alignment: .topLeading) {
                        TierBadge(tier: template.access.tier, expiry: expiry, adOffered: adOffered)
                            .padding(8)
                    }
                Text(template.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .padding(8)
            .background(AppColors.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? AppColors.accent : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(template.displayName)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(hint(template, expiry: expiry, adOffered: adOffered))
    }

    private func choose(_ template: CatalogTemplate, decision: AccessDecision) {
        if decision.allowsSelection && decision.template.id == template.id {
            selection = template.id
            return
        }
        switch template.access.tier {
        case .pro, .unknown:
            reward = nil
            onNeedPro()
        case .rewarded:
            if let offer = catalog.availableOffer(catalog.templateOffer(template), isPro: purchases.isPro) {
                reward = offer
            } else {
                onNeedPro()
            }
        case .free:
            selection = template.id
        }
    }

    private func hint(_ template: CatalogTemplate, expiry: Date?, adOffered: Bool) -> String {
        if let expiry {
            return RewardTimeLeft.label(until: expiry, now: .now)
        }
        switch template.access.tier {
        case .free: return String(localized: "Free theme")
        case .rewarded where adOffered: return String(localized: "Watch an ad to unlock")
        case .rewarded: return String(localized: "Pro theme")
        case .pro, .unknown: return String(localized: "Pro theme")
        }
    }
}

private struct ThemeSection: Identifiable {
    var id: String
    var title: String
    var subtitle: String?
    var templates: [CatalogTemplate]
}

struct TierBadge: View {
    var tier: AccessTier
    var expiry: Date?
    /// False when no rewarded ad is available, so a rewarded theme reads as Pro.
    var adOffered = true

    private var showsWatchAd: Bool { tier == .rewarded && adOffered }

    var body: some View {
        Text(label)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(.white)
            .background(color.opacity(0.92), in: Capsule())
            .accessibilityLabel(label)
    }

    var label: String {
        if let expiry {
            return RewardTimeLeft.label(until: expiry, now: .now)
        }
        if showsWatchAd { return String(localized: "Watch ad") }
        return tier == .free ? String(localized: "Free") : String(localized: "Pro")
    }

    private var color: Color {
        if expiry != nil { return Color(hex: "2F6F4E") }
        if showsWatchAd { return Color(hex: "8A5A12") }
        return tier == .free ? Color(hex: "3F6B4E") : AppColors.accent
    }
}

struct ThemeSummaryRow: View {
    var themeID: String
    @Environment(CatalogController.self) private var catalog
    @Environment(PurchaseManager.self) private var purchases

    var body: some View {
        let template = catalog.catalog.template(id: themeID) ?? catalog.decision(id: themeID, isPro: true).template
        let theme = Theme(template: template)
        let expiry = catalog.ledger.templateExpiry(id: template.id, now: .now)
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(theme.gradient)
                .frame(width: 44, height: 44)
                .overlay {
                    Text(String(theme.name.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(theme.prefersLightText ? Color.white : theme.foreground)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(theme.name)
                    .font(.body)
                Text(TierBadge(
                    tier: template.access.tier,
                    expiry: expiry,
                    adOffered: catalog.offersRewarded(catalog.templateOffer(template), isPro: purchases.isPro)
                ).label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}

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
        let collections = catalog.catalog.collections.sorted { $0.sortOrder < $1.sortOrder }
        var used = Set<String>()
        var result: [ThemeSection] = collections.compactMap { collection in
            let items = templates.filter { $0.collectionId == collection.id }
            guard !items.isEmpty else { return nil }
            items.forEach { used.insert($0.id) }
            return ThemeSection(id: collection.id, title: collection.name, subtitle: collection.description, templates: items)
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
                        TierBadge(tier: template.access.tier, expiry: expiry)
                            .padding(8)
                    }
                Text(template.name)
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
        .accessibilityLabel(template.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(hint(template, decision: decision, expiry: expiry))
    }

    private func choose(_ template: CatalogTemplate, decision: AccessDecision) {
        if decision.allowsSelection && decision.template.id == template.id {
            selection = template.id
            return
        }
        switch template.access.tier {
        case .pro, .unknown:
            reward = nil
        case .rewarded:
            reward = catalog.templateOffer(template)
        case .free:
            selection = template.id
        }
        if template.access.tier == .pro || template.access.tier == .unknown {
            onNeedPro()
        }
    }

    private func hint(_ template: CatalogTemplate, decision: AccessDecision, expiry: Date?) -> String {
        if let expiry {
            return RewardTimeLeft.label(until: expiry, now: .now)
        }
        switch template.access.tier {
        case .free: return String(localized: "Free theme")
        case .rewarded: return String(localized: "Watch an ad to unlock")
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
        switch tier {
        case .free: return String(localized: "Free")
        case .rewarded: return String(localized: "Watch ad")
        case .pro, .unknown: return String(localized: "Pro")
        }
    }

    private var color: Color {
        if expiry != nil { return Color(hex: "2F6F4E") }
        switch tier {
        case .free: return Color(hex: "3F6B4E")
        case .rewarded: return Color(hex: "8A5A12")
        case .pro, .unknown: return AppColors.accent
        }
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
                Text(TierBadge(tier: template.access.tier, expiry: expiry).label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}

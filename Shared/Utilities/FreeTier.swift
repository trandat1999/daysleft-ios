import Foundation

enum FreeTier {
    static let maxEvents = 2

    static func canCreateEvent(existingCount: Int, isPro: Bool) -> Bool {
        isPro || existingCount < maxEvents
    }

    static func canUseTheme(isPremium: Bool, isPro: Bool) -> Bool {
        isPro || !isPremium
    }

    static func canUseLargeWidget(isPro: Bool) -> Bool {
        isPro
    }
}

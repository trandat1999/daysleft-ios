import Foundation

enum FreeTier {
    static let maxEvents = 2

    static func canCreateEvent(existingCount: Int, isPro: Bool, limit: Int? = nil) -> Bool {
        isPro || existingCount < (limit ?? maxEvents)
    }

    static func canUseTheme(isPremium: Bool, isPro: Bool) -> Bool {
        isPro || !isPremium
    }

    static func canUseLargeWidget(isPro: Bool, rewarded: Bool = false) -> Bool {
        isPro || rewarded
    }
}

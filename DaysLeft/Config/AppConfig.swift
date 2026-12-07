import Foundation

enum AppConfig {
    /// RevenueCat public SDK key. This is a client key, not a secret.
    /// Replace it before release. While it still contains "REPLACE", the app
    /// talks to StoreKit directly so the local StoreKit configuration file works.
    static let revenueCatPublicAPIKey = "appl_REPLACE_WITH_REVENUECAT_PUBLIC_SDK_KEY"
    static let entitlementID = "pro"
    static let monthlyProductID = "com.datnuclear.daysleft.monthly"
    static let yearlyProductID = "com.datnuclear.daysleft.yearly"
    static let lifetimeProductID = "com.datnuclear.daysleft.lifetime"

    static let productIDs = [monthlyProductID, yearlyProductID, lifetimeProductID]

    /// Replace these with the hosted policy pages before App Review.
    static let termsURL = URL(string: "https://example.com/daysleft/terms")!
    static let privacyURL = URL(string: "https://example.com/daysleft/privacy")!

    static var usesRevenueCat: Bool {
        !revenueCatPublicAPIKey.contains("REPLACE")
    }
}

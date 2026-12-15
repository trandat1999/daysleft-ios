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
    // Hosted on GitHub Pages from the daysleft-legal repository.
    static let termsURL = URL(string: "https://trandat1999.github.io/daysleft-legal/terms/")!
    static let privacyURL = URL(string: "https://trandat1999.github.io/daysleft-legal/privacy/")!
    static let supportURL = URL(string: "https://trandat1999.github.io/daysleft-legal/")!

    /// Google sample ids. Debug builds use these when the server sends an empty ad unit.
    /// Replace `GAD_APPLICATION_ID` in Config/Shared.xcconfig before release.
    static let testBannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"
    static let testInterstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    static let testRewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    static var usesRevenueCat: Bool {
        !revenueCatPublicAPIKey.contains("REPLACE")
    }
}

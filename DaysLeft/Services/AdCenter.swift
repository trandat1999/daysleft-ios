import AppTrackingTransparency
import Foundation
import GoogleMobileAds
import Observation
import UIKit
import UserMessagingPlatform

@MainActor
@Observable
final class AdCenter {
    static let shared = AdCenter()

    private(set) var canRequestAds = false
    private(set) var privacyOptionsRequired = false
    private(set) var lastError: String?
    var pendingInterstitial = false
    /// True while the explainer before the system tracking prompt is on screen.
    var showsTrackingPrimer = false

    private var started = false
    private var impressions: [String: AdImpressionLog] = [:]
    private var retainedRewarded: RewardedAd?
    private var retainedInterstitial: InterstitialAd?
    private var retainedDelegate: FullScreenAdRelay?
    private var preloadedRewarded: (unit: String, ad: RewardedAd, loadedAt: Date)?
    private var isPreloading = false
    private var isStarting = false
    private var primerContinuation: CheckedContinuation<Void, Never>?

    #if DEBUG
    var debugForceTestAds = UserDefaults.standard.bool(forKey: "debugForceTestAds") {
        didSet { UserDefaults.standard.set(debugForceTestAds, forKey: "debugForceTestAds") }
    }
    #endif

    private init() {
        impressions = CatalogDisk.loadImpressions()
    }

    /// Asks for consent and tracking only once onboarding is done and the server has ads turned on,
    /// so a new user's first screen is the app and not two system dialogs.
    func start(isPro: Bool, onboardingDone: Bool) async {
        // Launch and the first foreground both call this; one pass at a time.
        guard !isStarting else { return }
        isStarting = true
        defer { isStarting = false }
        _ = CatalogDisk.firstLaunch()
        resetSessionCounts()
        let config = CatalogStore.shared.config()
        if isPro && config.pro.removesAds {
            canRequestAds = false
            return
        }
        guard onboardingDone, config.ads.masterEnabled || forcesTestAds else { return }
        await gatherConsent()
        guard canRequestAds else { return }
        await requestTrackingIfNeeded()
        if !started {
            started = true
            MobileAds.shared.start(completionHandler: nil)
        }
        await preloadRewarded(isPro: isPro)
    }

    func noteEventSaved() {
        let saves = CatalogDisk.recordSave()
        pendingInterstitial = InterstitialGrace.allows(
            firstLaunch: CatalogDisk.firstLaunch(),
            saves: saves,
            now: .now,
            calendar: .current
        )
    }

    /// Called by the explainer's button; the system prompt follows.
    func finishTrackingPrimer() {
        showsTrackingPrimer = false
        primerContinuation?.resume()
        primerContinuation = nil
    }

    func showPendingInterstitial(isPro: Bool) async {
        guard pendingInterstitial else { return }
        pendingInterstitial = false
        await showInterstitial(isPro: isPro)
    }

    func showRewarded(placementID: String, unlockable: AdUnlockable, isPro: Bool) async -> Bool {
        lastError = nil
        guard let placement = rewardedPlacement(id: placementID, unlockable: unlockable),
              let unit = unitID(placement: placement, isPro: isPro) else {
            lastError = String(localized: "That ad is turned off.")
            return false
        }
        guard frequencyAllows(placement) else {
            lastError = String(localized: "Ad limit reached for now. Pro removes the wait.")
            return false
        }
        guard canRequestAds || forcesTestAds else {
            lastError = String(localized: "Ads need a privacy choice first.")
            return false
        }
        do {
            let ad = try await rewardedAd(unit: unit)
            retainedRewarded = ad
            guard let controller = InterfaceFinder.topViewController() else {
                lastError = String(localized: "The ad could not be shown.")
                return false
            }
            return await withCheckedContinuation { continuation in
                let relay = FullScreenAdRelay()
                retainedDelegate = relay
                var resumed = false
                let finish: (Bool) -> Void = { earned in
                    guard !resumed else { return }
                    resumed = true
                    continuation.resume(returning: earned)
                }
                relay.onDismiss = { [weak self] in
                    self?.retainedRewarded = nil
                    finish(false)
                    Task { await self?.preloadRewarded(isPro: isPro) }
                }
                relay.onFail = { [weak self] error in
                    self?.lastError = error.localizedDescription
                    self?.retainedRewarded = nil
                    finish(false)
                }
                ad.fullScreenContentDelegate = relay
                ad.present(from: controller) { [weak self] in
                    self?.recordImpression(placement.id)
                    finish(true)
                }
            }
        } catch {
            if Self.isNoFill(error) {
                // No advertiser bought this slot (common in some countries). The user did what was
                // asked, so unlock anyway; the impression still counts toward the caps.
                recordImpression(placement.id)
                return true
            }
            lastError = String(localized: "The ad did not load. Check your connection and try again.")
            return false
        }
    }

    /// Loads one rewarded ad ahead of time so "Watch ad" starts at once on slow networks.
    func preloadRewarded(isPro: Bool) async {
        guard !isPreloading, canRequestAds || forcesTestAds else { return }
        let ads = CatalogStore.shared.config().ads
        guard let placement = ads.placements.first(where: { $0.resolvedFormat == .rewarded && ($0.enabled || forcesTestAds) }),
              let unit = unitID(placement: placement, isPro: isPro) else { return }
        if let cached = preloadedRewarded, cached.unit == unit, Self.isFresh(cached.loadedAt) { return }
        isPreloading = true
        defer { isPreloading = false }
        if let ad = try? await RewardedAd.load(with: unit, request: Request()) {
            preloadedRewarded = (unit, ad, .now)
        }
    }

    private func rewardedAd(unit: String) async throws -> RewardedAd {
        if let cached = preloadedRewarded, cached.unit == unit, Self.isFresh(cached.loadedAt) {
            preloadedRewarded = nil
            return cached.ad
        }
        return try await RewardedAd.load(with: unit, request: Request())
    }

    /// Loaded ads expire after an hour; drop them a little earlier.
    private static func isFresh(_ loadedAt: Date) -> Bool {
        Date.now.timeIntervalSince(loadedAt) < 55 * 60
    }

    private static func isNoFill(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == GoogleMobileAds.RequestError.errorDomain && nsError.code == GoogleMobileAds.RequestError.Code.noFill.rawValue
    }

    func showInterstitial(isPro: Bool) async {
        guard let placement = CatalogStore.shared.config().ads.placement(format: .interstitial)
                ?? CatalogStore.shared.config().ads.placement(id: "interstitial_after_save"),
              placement.resolvedFormat == .interstitial,
              let unit = unitID(placement: placement, isPro: isPro) else { return }
        guard frequencyAllows(placement) else { return }
        guard canRequestAds || forcesTestAds else { return }
        do {
            let ad = try await InterstitialAd.load(with: unit, request: Request())
            retainedInterstitial = ad
            guard let controller = InterfaceFinder.topViewController() else { return }
            let relay = FullScreenAdRelay()
            retainedDelegate = relay
            relay.onDismiss = { [weak self] in self?.retainedInterstitial = nil }
            ad.fullScreenContentDelegate = relay
            recordImpression(placement.id)
            ad.present(from: controller)
        } catch {
            return
        }
    }

    func bannerUnitID(isPro: Bool) -> String? {
        // Wait for consent and the tracking answer, so the first banner request already knows them.
        guard started else { return nil }
        let config = CatalogStore.shared.config()
        guard let placement = config.ads.placement(format: .banner) ?? config.ads.placement(id: "banner_home"),
              placement.resolvedFormat == .banner else { return nil }
        return unitID(placement: placement, isPro: isPro)
    }

    func presentPrivacyOptions() async {
        guard let controller = InterfaceFinder.topViewController() else { return }
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: controller)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private var forcesTestAds: Bool {
        #if DEBUG
        return debugForceTestAds
        #else
        return false
        #endif
    }

    /// True when "Watch ad" should be offered for this unlock. Otherwise the UI offers Pro.
    /// Takes the config so SwiftUI views that pass `catalog.config` update when it changes.
    func offersRewarded(_ offer: RewardOffer, config: RemoteConfigSnapshot, isPro: Bool) -> Bool {
        if isPro && config.pro.removesAds { return false }
        if forcesTestAds { return true }
        #if DEBUG
        let allowsEmptyUnit = true
        #else
        let allowsEmptyUnit = false
        #endif
        return config.ads.offersRewarded(id: offer.placementID, unlockable: offer.unlockable, allowsEmptyUnit: allowsEmptyUnit)
    }

    private func rewardedPlacement(id: String, unlockable: AdUnlockable) -> AdPlacement? {
        let ads = CatalogStore.shared.config().ads
        if let enabled = ads.enabledRewardedPlacement(id: id, unlockable: unlockable) {
            return enabled
        }
        // Disabled placements are only reachable here when Debug forces test ads.
        if let match = ads.placement(format: .rewarded, unlockable: unlockable) {
            return match
        }
        if let byID = ads.placement(id: id), byID.resolvedFormat == .rewarded {
            return byID
        }
        return nil
    }

    private func unitID(placement: AdPlacement, isPro: Bool) -> String? {
        let config = CatalogStore.shared.config()
        if isPro && config.pro.removesAds { return nil }
        guard config.ads.masterEnabled || forcesTestAds else { return nil }
        guard placement.enabled || forcesTestAds else { return nil }
        if forcesTestAds { return testUnit(placement.resolvedFormat) }
        if placement.adUnitId.isEmpty {
            #if DEBUG
            return testUnit(placement.resolvedFormat)
            #else
            return nil
            #endif
        }
        return placement.adUnitId
    }

    private func frequencyAllows(_ placement: AdPlacement) -> Bool {
        var checked = placement
        if forcesTestAds { checked.enabled = true }
        let log = impressions[placement.id] ?? .empty
        return AdFrequency.allows(placement: checked, log: log, now: .now, calendar: .current)
    }

    private func recordImpression(_ placementID: String) {
        let next = AdFrequency.record(
            log: impressions[placementID] ?? .empty,
            now: .now,
            calendar: .current
        )
        impressions[placementID] = next
        CatalogDisk.saveImpressions(impressions)
    }

    private func resetSessionCounts() {
        for key in impressions.keys {
            impressions[key]?.sessionCount = 0
        }
        CatalogDisk.saveImpressions(impressions)
    }

    private func gatherConsent() async {
        guard let controller = InterfaceFinder.topViewController() else { return }
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
            try await ConsentForm.loadAndPresentIfRequired(from: controller)
        } catch {
            lastError = error.localizedDescription
        }
        canRequestAds = ConsentInformation.shared.canRequestAds
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    private func requestTrackingIfNeeded() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        // Explain first; people who know why are more likely to allow it.
        await withCheckedContinuation { continuation in
            primerContinuation = continuation
            showsTrackingPrimer = true
        }
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    private func testUnit(_ format: AdFormat) -> String {
        switch format {
        case .banner: AppConfig.testBannerAdUnitID
        case .interstitial: AppConfig.testInterstitialAdUnitID
        case .rewarded, .unknown: AppConfig.testRewardedAdUnitID
        }
    }
}

enum InterfaceFinder {
    @MainActor
    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let root = scene?.keyWindow?.rootViewController
        var controller = root
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }
}

private final class FullScreenAdRelay: NSObject, FullScreenContentDelegate {
    var onDismiss: () -> Void = {}
    var onFail: (Error) -> Void = { _ in }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        onDismiss()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        onFail(error)
    }
}

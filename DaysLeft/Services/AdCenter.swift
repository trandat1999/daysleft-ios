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

    private var started = false
    private var impressions: [String: AdImpressionLog] = [:]
    private var retainedRewarded: RewardedAd?
    private var retainedInterstitial: InterstitialAd?
    private var retainedDelegate: FullScreenAdRelay?

    #if DEBUG
    var debugForceTestAds = UserDefaults.standard.bool(forKey: "debugForceTestAds") {
        didSet { UserDefaults.standard.set(debugForceTestAds, forKey: "debugForceTestAds") }
    }
    #endif

    private init() {
        impressions = CatalogDisk.loadImpressions()
    }

    func start(isPro: Bool) async {
        resetSessionCounts()
        let config = CatalogStore.shared.config()
        if isPro && config.pro.removesAds {
            canRequestAds = false
            return
        }
        await gatherConsent()
        guard canRequestAds else { return }
        await requestTrackingIfNeeded()
        if !started {
            started = true
            MobileAds.shared.start(completionHandler: nil)
        }
    }

    func noteEventSaved() {
        pendingInterstitial = true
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
            let ad = try await RewardedAd.load(with: unit, request: Request())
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
            lastError = error.localizedDescription
            return false
        }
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

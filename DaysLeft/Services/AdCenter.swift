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
            MobileAds.shared.start()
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

    func showRewarded(placementID: String, isPro: Bool) async -> Bool {
        lastError = nil
        guard let unit = unitID(placementID: placementID, kind: .rewarded, isPro: isPro) else {
            lastError = String(localized: "That ad is turned off.")
            return false
        }
        guard frequencyAllows(placementID) else {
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
                    self?.recordImpression(placementID)
                    finish(true)
                }
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    func showInterstitial(isPro: Bool) async {
        let placementID = "interstitial_after_save"
        guard let unit = unitID(placementID: placementID, kind: .interstitial, isPro: isPro) else { return }
        guard frequencyAllows(placementID) else { return }
        guard canRequestAds || forcesTestAds else { return }
        do {
            let ad = try await InterstitialAd.load(with: unit, request: Request())
            retainedInterstitial = ad
            guard let controller = InterfaceFinder.topViewController() else { return }
            let relay = FullScreenAdRelay()
            retainedDelegate = relay
            relay.onDismiss = { [weak self] in self?.retainedInterstitial = nil }
            ad.fullScreenContentDelegate = relay
            recordImpression(placementID)
            ad.present(from: controller)
        } catch {
            return
        }
    }

    func bannerUnitID(isPro: Bool) -> String? {
        unitID(placementID: "banner_home", kind: .banner, isPro: isPro)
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

    private func unitID(placementID: String, kind: AdKind, isPro: Bool) -> String? {
        let config = CatalogStore.shared.config()
        if isPro && config.pro.removesAds { return nil }
        guard config.ads.masterEnabled || forcesTestAds else { return nil }
        let placement = config.ads.placement(id: placementID)
        let enabled = placement?.enabled == true || forcesTestAds
        guard enabled else { return nil }
        if forcesTestAds { return testUnit(kind) }
        let remote = placement?.adUnitId ?? ""
        if remote.isEmpty {
            #if DEBUG
            return testUnit(kind)
            #else
            return nil
            #endif
        }
        return remote
    }

    private func frequencyAllows(_ placementID: String) -> Bool {
        let config = CatalogStore.shared.config()
        guard var placement = config.ads.placement(id: placementID) else { return true }
        if forcesTestAds { placement = AdPlacement(
            id: placement.id,
            enabled: true,
            adUnitId: placement.adUnitId,
            capPerSession: placement.capPerSession,
            capPerDay: placement.capPerDay,
            minIntervalSeconds: placement.minIntervalSeconds
        ) }
        let log = impressions[placementID] ?? .empty
        return AdFrequency.allows(placement: placement, log: log, now: .now, calendar: .current)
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

    private func testUnit(_ kind: AdKind) -> String {
        switch kind {
        case .banner: AppConfig.testBannerAdUnitID
        case .interstitial: AppConfig.testInterstitialAdUnitID
        case .rewarded: AppConfig.testRewardedAdUnitID
        }
    }
}

private enum AdKind {
    case banner
    case interstitial
    case rewarded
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

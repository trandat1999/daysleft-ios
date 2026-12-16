import GoogleMobileAds
import SwiftUI
import UIKit

/// Anchored adaptive banner: as wide as the screen, 50 to 90 points high. It earns more than a fixed
/// 320x50 banner. The newer "large" size can reach 150 points, too much of the event list, so this keeps
/// the standard size even though the SDK marks it deprecated; revisit when the SDK drops it.
struct AdaptiveBannerView: View {
    var adUnitID: String

    var body: some View {
        // Sized from the screen width so the banner keeps one size across layout passes.
        let size = currentOrientationAnchoredAdaptiveBanner(width: Self.screenWidth)
        BannerAdView(adUnitID: adUnitID, adSize: size)
            .frame(width: size.size.width, height: size.size.height)
            .frame(maxWidth: .infinity)
    }

    private static var screenWidth: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.screen.bounds.width ?? 375
    }
}

struct BannerAdView: UIViewRepresentable {
    var adUnitID: String
    var adSize: AdSize

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = adUnitID
        banner.rootViewController = InterfaceFinder.topViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        var reload = false
        if uiView.adUnitID != adUnitID {
            uiView.adUnitID = adUnitID
            reload = true
        }
        if !isAdSizeEqualToSize(size1: uiView.adSize, size2: adSize) {
            uiView.adSize = adSize
            reload = true
        }
        uiView.rootViewController = InterfaceFinder.topViewController()
        if reload { uiView.load(Request()) }
    }
}

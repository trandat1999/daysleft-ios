import StoreKit
import UIKit

enum ReviewPrompt {
    private static let firstEventKey = "firstEventAt"
    private static let didRequestKey = "didRequestReview"

    /// Asks once, a few days after the first event exists. Apple shows the prompt only sometimes.
    static func considerRequesting(eventCount: Int) {
        let defaults = UserDefaults.standard
        guard eventCount > 0 else { return }
        if defaults.object(forKey: firstEventKey) == nil {
            defaults.set(Date.now.timeIntervalSince1970, forKey: firstEventKey)
        }
        guard !defaults.bool(forKey: didRequestKey) else { return }
        guard let stamp = defaults.object(forKey: firstEventKey) as? Double else { return }
        let firstEvent = Date(timeIntervalSince1970: stamp)
        guard Date.now.timeIntervalSince(firstEvent) > 3 * 24 * 60 * 60 else { return }
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        defaults.set(true, forKey: didRequestKey)
        SKStoreReviewController.requestReview(in: scene)
    }
}

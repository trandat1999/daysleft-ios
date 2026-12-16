import Observation
import RevenueCat
import StoreKit
import WidgetKit

struct PaywallPlan: Identifiable, Equatable {
    enum Kind: Equatable {
        case monthly
        case yearly
        case lifetime
    }

    var id: String
    var kind: Kind
    var title: String
    var price: String
    var cadence: String
    var trialText: String?
    var sortRank: Int
}

@MainActor
@Observable
final class PurchaseManager {
    private(set) var isPro: Bool
    private(set) var plans: [PaywallPlan] = []
    private(set) var isLoading = false
    private(set) var lastError: String?

    private var didStart = false
    private var usesRevenueCat = false
    private var productsByID: [String: Product] = [:]
    private var packagesByID: [String: Package] = [:]

    init() {
        isPro = EntitlementStore.isPro
    }

    func start() async {
        if !didStart {
            didStart = true
            if AppConfig.usesRevenueCat {
                #if DEBUG
                Purchases.logLevel = .debug
                #else
                Purchases.logLevel = .warn
                #endif
                Purchases.configure(withAPIKey: AppConfig.revenueCatPublicAPIKey)
                usesRevenueCat = true
            }
            observeStoreKit()
        }
        await refresh()
    }

    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        if usesRevenueCat {
            await refreshRevenueCat()
        } else {
            await refreshStoreKit()
        }
    }

    func purchase(productID: String) async {
        lastError = nil
        if usesRevenueCat {
            await purchaseRevenueCat(productID)
        } else {
            await purchaseStoreKit(productID)
        }
    }

    func restore() async {
        lastError = nil
        if usesRevenueCat {
            do {
                let info = try await Purchases.shared.restorePurchases()
                apply(isActive: info.entitlements[entitlementID]?.isActive == true)
            } catch {
                lastError = error.localizedDescription
            }
        } else {
            do {
                try await AppStore.sync()
                await refreshStoreEntitlement()
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    func setDebugForcePro(_ enabled: Bool) {
        EntitlementStore.debugForcePro = enabled
        isPro = EntitlementStore.isPro
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func refreshRevenueCat() async {
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(isActive: info.entitlements[entitlementID]?.isActive == true)
            let offerings = try await Purchases.shared.offerings()
            let packages = offerings.current?.availablePackages ?? []
            packagesByID = Dictionary(uniqueKeysWithValues: packages.map { ($0.storeProduct.productIdentifier, $0) })
            plans = packages.map { plan(from: $0) }.sorted { $0.sortRank < $1.sortRank }
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func refreshStoreKit() async {
        do {
            let products = try await Product.products(for: productIDs)
            productsByID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
            plans = products.map { plan(from: $0) }.sorted { $0.sortRank < $1.sortRank }
            await refreshStoreEntitlement()
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func purchaseRevenueCat(_ productID: String) async {
        guard let package = packagesByID[productID] else {
            lastError = String(localized: "That plan is unavailable.")
            return
        }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return }
            apply(isActive: result.customerInfo.entitlements[entitlementID]?.isActive == true)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func purchaseStoreKit(_ productID: String) async {
        guard let product = productsByID[productID] else {
            lastError = String(localized: "That plan is unavailable.")
            return
        }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshStoreEntitlement()
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func refreshStoreEntitlement() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard productIDs.contains(transaction.productID) else { continue }
            guard transaction.revocationDate == nil else { continue }
            if let expiration = transaction.expirationDate, expiration < .now { continue }
            active = true
        }
        apply(isActive: active)
    }

    private func observeStoreKit() {
        Task {
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                if !usesRevenueCat {
                    await refreshStoreEntitlement()
                }
            }
        }
    }

    private func apply(isActive: Bool) {
        let storedChanged = EntitlementStore.storedPro != isActive
        EntitlementStore.storedPro = isActive
        let resolved = EntitlementStore.isPro
        let visibleChanged = isPro != resolved
        isPro = resolved
        if storedChanged || visibleChanged {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func plan(from package: Package) -> PaywallPlan {
        let productID = package.storeProduct.productIdentifier
        let kind = kind(for: productID, packageType: package.packageType)
        return PaywallPlan(
            id: productID,
            kind: kind,
            title: title(for: kind),
            price: package.storeProduct.localizedPriceString,
            cadence: cadence(for: kind),
            trialText: trialText(from: package.storeProduct.introductoryDiscount),
            sortRank: rank(for: kind)
        )
    }

    private func plan(from product: Product) -> PaywallPlan {
        let kind = kind(for: product.id, packageType: nil)
        return PaywallPlan(
            id: product.id,
            kind: kind,
            title: title(for: kind),
            price: product.displayPrice,
            cadence: cadence(for: kind),
            trialText: storeKitTrial(product),
            sortRank: rank(for: kind)
        )
    }

    private func kind(for productID: String, packageType: PackageType?) -> PaywallPlan.Kind {
        let products = CatalogStore.shared.config().pro.products
        switch productID {
        case products.monthly, AppConfig.monthlyProductID: return .monthly
        case products.lifetime, AppConfig.lifetimeProductID: return .lifetime
        case products.yearly, AppConfig.yearlyProductID: return .yearly
        default:
            switch packageType {
            case .monthly: return .monthly
            case .lifetime: return .lifetime
            default: return .yearly
            }
        }
    }

    private var productIDs: [String] {
        let products = CatalogStore.shared.config().pro.products
        let ids = [products.monthly, products.yearly, products.lifetime].filter { !$0.isEmpty }
        return ids.isEmpty ? AppConfig.productIDs : ids
    }

    private var entitlementID: String {
        let id = CatalogStore.shared.config().pro.entitlement
        return id.isEmpty ? AppConfig.entitlementID : id
    }

    private func title(for kind: PaywallPlan.Kind) -> String {
        switch kind {
        case .monthly: String(localized: "Monthly")
        case .yearly: String(localized: "Yearly")
        case .lifetime: String(localized: "Lifetime")
        }
    }

    private func cadence(for kind: PaywallPlan.Kind) -> String {
        switch kind {
        case .monthly: String(localized: "per month")
        case .yearly: String(localized: "per year")
        case .lifetime: String(localized: "One-time purchase")
        }
    }

    private func rank(for kind: PaywallPlan.Kind) -> Int {
        switch kind {
        case .yearly: 0
        case .monthly: 1
        case .lifetime: 2
        }
    }

    private func trialText(from discount: StoreProductDiscount?) -> String? {
        guard let discount, discount.paymentMode == .freeTrial else { return nil }
        let unit: TrialUnit = switch discount.subscriptionPeriod.unit {
        case .day: .day
        case .week: .week
        case .month: .month
        case .year: .year
        @unknown default: .day
        }
        return freeTrial(value: discount.subscriptionPeriod.value, unit: unit)
    }

    private func storeKitTrial(_ product: Product) -> String? {
        guard let offer = product.subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return nil }
        let unit: TrialUnit = switch offer.period.unit {
        case .day: .day
        case .week: .week
        case .month: .month
        case .year: .year
        @unknown default: .day
        }
        return freeTrial(value: offer.period.value, unit: unit)
    }

    private enum TrialUnit {
        case day, week, month, year
    }

    /// "3-day free trial". One plural entry per unit so each language can inflect it.
    private func freeTrial(value: Int, unit: TrialUnit) -> String {
        switch unit {
        case .day: String(localized: "trial.days", defaultValue: "\(value)-day free trial")
        case .week: String(localized: "trial.weeks", defaultValue: "\(value)-week free trial")
        case .month: String(localized: "trial.months", defaultValue: "\(value)-month free trial")
        case .year: String(localized: "trial.years", defaultValue: "\(value)-year free trial")
        }
    }
}

import SwiftUI

struct RewardPromptView: View {
    var offer: RewardOffer
    var onFinished: (Bool) -> Void

    @Environment(CatalogController.self) private var catalog
    @Environment(PurchaseManager.self) private var purchases
    @Environment(AdCenter.self) private var ads
    @Environment(\.dismiss) private var dismiss
    @State private var isWorking = false
    @State private var showPaywall = false

    /// Config can turn ads off while this sheet is open. Then only Pro is offered.
    private var adOffered: Bool {
        catalog.offersRewarded(offer, isPro: purchases.isPro)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text(offer.title)
                    .font(.largeTitle.weight(.semibold))
                Text(adOffered ? offer.message : String(localized: "Get Pro to unlock it."))
                    .font(.body)
                    .foregroundStyle(.secondary)
                if let lastError = ads.lastError {
                    Text(lastError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                if adOffered {
                    Button {
                        watch()
                    } label: {
                        Text(isWorking ? String(localized: "Loading ad") : String(localized: "Watch ad"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isWorking)
                    Button("Go Pro") { showPaywall = true }
                        .frame(maxWidth: .infinity)
                } else {
                    Button {
                        showPaywall = true
                    } label: {
                        Text("Go Pro")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                Spacer()
            }
            .padding(24)
            .background(AppColors.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        onFinished(false)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environment(purchases)
                    .environment(catalog)
            }
            .onChange(of: purchases.isPro) { _, isPro in
                if isPro {
                    onFinished(true)
                    dismiss()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func watch() {
        isWorking = true
        Task {
            let earned = await ads.showRewarded(
                placementID: offer.placementID,
                unlockable: offer.unlockable,
                isPro: purchases.isPro
            )
            if earned {
                catalog.grant(offer)
                onFinished(true)
                dismiss()
            }
            isWorking = false
        }
    }
}

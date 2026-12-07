import SwiftUI

struct PaywallView: View {
    @Environment(PurchaseManager.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID: String?
    @State private var isPurchasing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("DaysLeft Pro")
                        .font(.largeTitle.weight(.semibold))
                    Text("Unlimited events, every theme, the large widget, and iCloud sync.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    if purchases.isLoading && purchases.plans.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    } else if purchases.plans.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Plans could not be loaded.")
                            Button("Try again") {
                                Task { await purchases.refresh() }
                            }
                        }
                    } else {
                        ForEach(purchases.plans) { plan in
                            planButton(plan)
                        }
                    }

                    if let lastError = purchases.lastError {
                        Text(lastError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    Button(action: purchaseSelected) {
                        Text("Continue")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(selectedPlan == nil || isPurchasing)

                    Button("Restore Purchases") {
                        Task { await purchases.restore() }
                    }
                    .frame(maxWidth: .infinity)

                    Text("Payment is charged to your Apple ID account. A subscription renews automatically unless you cancel at least 24 hours before the end of the current period. You can manage and cancel subscriptions in Settings.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 16) {
                        Link("Terms", destination: AppConfig.termsURL)
                        Link("Privacy", destination: AppConfig.privacyURL)
                    }
                    .font(.footnote.weight(.semibold))
                }
                .padding(24)
            }
            .background(AppColors.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: purchases.plans.map(\.id), initial: true) { _, _ in
                if selectedID == nil {
                    selectedID = purchases.plans.first { $0.kind == .yearly }?.id ?? purchases.plans.first?.id
                }
            }
        }
    }

    private var selectedPlan: PaywallPlan? {
        purchases.plans.first { $0.id == selectedID }
    }

    private func planButton(_ plan: PaywallPlan) -> some View {
        let selected = plan.id == selectedID
        return Button {
            selectedID = plan.id
        } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(plan.title)
                            .font(.headline)
                        if plan.kind == .yearly {
                            Text("Best value")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(hex: "C73E66").opacity(0.15), in: Capsule())
                        }
                    }
                    Text(plan.cadence)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let trial = plan.trialText {
                        Text(trial)
                            .font(.subheadline.weight(.medium))
                    }
                }
                Spacer()
                Text(plan.price)
                    .font(.headline)
            }
            .padding(16)
            .background(AppColors.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? Color(hex: "C73E66") : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func purchaseSelected() {
        guard let selectedPlan else { return }
        isPurchasing = true
        Task {
            await purchases.purchase(productID: selectedPlan.id)
            isPurchasing = false
            if purchases.isPro { dismiss() }
        }
    }
}

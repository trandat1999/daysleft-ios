import SwiftUI

struct UpdatePromptView: View {
    var policy: UpdatePolicy
    var forced: Bool
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(forced ? String(localized: "Update required") : String(localized: "Update available"))
                .font(.largeTitle.weight(.semibold))
            Text(policy.message?.isEmpty == false ? policy.message! : String(localized: "A new version of DaysLeft is available."))
                .font(.body)
                .foregroundStyle(.secondary)
            if let url = storeURL {
                Link(destination: url) {
                    Text("Update")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            if !forced {
                Button("Not now", action: onClose)
                    .frame(maxWidth: .infinity)
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppColors.canvas)
        .interactiveDismissDisabled(forced)
    }

    private var storeURL: URL? {
        guard let raw = policy.storeUrl, let url = URL(string: raw), !raw.isEmpty else { return nil }
        return url
    }
}

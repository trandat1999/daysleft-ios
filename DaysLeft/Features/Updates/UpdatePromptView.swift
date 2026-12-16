import SwiftUI

struct UpdatePromptView: View {
    var policy: UpdatePolicy
    var forced: Bool
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(forced ? String(localized: "Update required") : String(localized: "Update available"))
                .font(.largeTitle.weight(.semibold))
            Text(policy.displayMessage?.isEmpty == false ? policy.displayMessage! : String(localized: "A new version of DaysLeft is available."))
                .font(.body)
                .foregroundStyle(.secondary)
            if let url = policy.storeURL {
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
}

extension UpdatePolicy {
    var storeURL: URL? {
        guard let raw = storeUrl, !raw.isEmpty, let url = URL(string: raw) else { return nil }
        return url
    }
}

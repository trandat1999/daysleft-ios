import SwiftUI

/// Shown once, right before the system tracking prompt, so the choice is not a surprise.
/// It has one button on purpose: the real choice is made in the system dialog that follows.
struct TrackingPrimerView: View {
    var onContinue: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hand.raised")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(AppColors.accent)
                .accessibilityHidden(true)
            Text("About the ads")
                .font(.title2.weight(.semibold))
            Text("A few ads keep DaysLeft free. Next, iOS asks whether apps may track you. Allowing it makes the ads more relevant. You see the same number of ads either way.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(action: onContinue) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.canvas.ignoresSafeArea())
    }
}

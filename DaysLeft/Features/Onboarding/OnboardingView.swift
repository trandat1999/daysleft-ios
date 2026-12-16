import SwiftUI
import UserNotifications

struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                pageOne.tag(0)
                pageTwo.tag(1)
                pageThree.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            controls
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
        }
        .background(AppColors.canvas.ignoresSafeArea())
    }

    private var pageOne: some View {
        VStack(spacing: 18) {
            Spacer()
            CountdownView(
                snapshot: EventSnapshot.gallerySamples()[0],
                theme: .sunset,
                layout: .small
            )
            .frame(width: 180, height: 180)
            .background(ThemeBackdrop(theme: .sunset, imageData: nil))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .accessibilityHidden(true)
            Text("The days that matter")
                .font(.largeTitle.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Anniversaries, the day you met, and the day you'll see them again. A countdown that stays on your screen.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(28)
    }

    private var pageTwo: some View {
        VStack(spacing: 18) {
            Spacer()
            HomeScreenIllustration()
                .accessibilityHidden(true)
            Text("On your Home Screen and Lock Screen")
                .font(.largeTitle.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Touch and hold the screen, tap the add button, then choose DaysLeft.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(28)
    }

    private var pageThree: some View {
        VStack(spacing: 18) {
            Spacer()
            ReminderIllustration()
                .accessibilityHidden(true)
            Text("A quiet reminder")
                .font(.largeTitle.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("We'll only remind you about events you add. You choose how early.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(28)
    }

    @ViewBuilder
    private var controls: some View {
        if page < 2 {
            Button(action: advance) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
        } else {
            VStack(spacing: 12) {
                Button(action: enableReminders) {
                    Text("Enable Reminders")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Not now", action: onFinish)
                    .font(.body.weight(.medium))
            }
        }
    }

    private func advance() {
        if reduceMotion {
            page += 1
        } else {
            withAnimation { page += 1 }
        }
    }

    private func enableReminders() {
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
            onFinish()
        }
    }
}

/// A small phone with a countdown widget, so the widget step shows what it gives.
private struct HomeScreenIllustration: View {
    private let sample = EventSnapshot.gallerySamples()[0]

    var body: some View {
        VStack(spacing: 12) {
            CountdownView(snapshot: sample, theme: .sunset, layout: .medium)
                .frame(width: 196, height: 92)
                .background(ThemeBackdrop(theme: .sunset, imageData: nil))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(40), spacing: 12), count: 4), spacing: 12) {
                ForEach(0..<8, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                        .frame(width: 40, height: 40)
                }
            }
        }
        .frame(width: 196)
        .padding(18)
        .background(AppColors.card, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 6)
        }
    }
}

/// A sample notification for the reminder step.
private struct ReminderIllustration: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(AppColors.card)
                Circle()
                    .fill(AppColors.accent)
                    .padding(5)
                Text(verbatim: "24")
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
            }
            .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(verbatim: "DaysLeft")
                        .font(.footnote.weight(.semibold))
                    Spacer()
                    Text("now")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("Mom's birthday is tomorrow")
                    .font(.subheadline.weight(.semibold))
                Text("1 day left 🎂")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: 320)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.vertical, 16)
            .frame(minHeight: 44)
            .foregroundStyle(.white)
            .background(AppColors.accent, in: Capsule())
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.85 : 1)
    }
}

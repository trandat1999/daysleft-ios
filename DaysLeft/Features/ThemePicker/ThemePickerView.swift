import SwiftUI

struct ThemePickerView: View {
    @Binding var selection: String
    var isPro: Bool
    var onLocked: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Theme.all) { theme in
                let locked = theme.isPremium && !isPro
                Button {
                    if locked {
                        onLocked()
                    } else {
                        selection = theme.id
                    }
                } label: {
                    ZStack(alignment: .topTrailing) {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(theme.gradient)
                            .frame(height: 72)
                            .overlay {
                                Text(theme.name)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(theme.prefersLightText ? Color.white : theme.primary)
                                    .multilineTextAlignment(.center)
                                    .padding(6)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(selection == theme.id ? Color(hex: "C73E66") : Color.clear, lineWidth: 3)
                            }
                        if locked {
                            Image(systemName: "lock.fill")
                                .font(.caption2.weight(.bold))
                                .padding(6)
                                .background(.black.opacity(0.35), in: Circle())
                                .foregroundStyle(.white)
                                .padding(6)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(theme.name)
                .accessibilityAddTraits(selection == theme.id ? .isSelected : [])
                .accessibilityHint(locked ? String(localized: "Pro theme, locked") : "")
            }
        }
    }
}

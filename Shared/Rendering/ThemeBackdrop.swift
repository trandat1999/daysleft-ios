import SwiftUI
import UIKit

struct ThemeBackdrop: View {
    var theme: Theme
    var imageData: Data?
    var isAccented: Bool = false

    var body: some View {
        if isAccented {
            Color.clear
        } else {
            ZStack {
                theme.background
                theme.gradient
                if theme.layout != .polaroid {
                    photo
                }
            }
        }
    }

    @ViewBuilder
    private var photo: some View {
        if let imageData, let image = UIImage(data: imageData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
            LinearGradient(
                colors: [.black.opacity(0.15), .black.opacity(0.55)],
                startPoint: .top,
                endPoint: .bottom
            )
        } else if let remote = theme.definition.backgroundImage,
                  let url = remote.url,
                  let data = RemoteImageStore.data(for: url),
                  let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: remote.contentMode.swiftUI)
            if let overlay = remote.overlayColor {
                Color(hex: overlay).opacity(remote.overlayOpacity ?? 0.35)
            }
        }
    }
}

extension ContentModeToken {
    var swiftUI: ContentMode {
        switch self {
        case .contain: .fit
        case .fill, .cover, .unknown: .fill
        }
    }
}

struct ThemeCardChrome: ViewModifier {
    var theme: Theme
    var shadowed: Bool

    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous))
            .overlay {
                if theme.chrome.borderWidth > 0 {
                    RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
                        .strokeBorder(
                            Color(hex: theme.chrome.borderColor ?? theme.colors.muted),
                            lineWidth: theme.chrome.borderWidth
                        )
                }
            }
            .shadow(
                color: shadowed && theme.chrome.shadow != .none ? .black.opacity(theme.chrome.shadow == .strong ? 0.28 : 0.12) : .clear,
                radius: theme.chrome.shadow == .strong ? 18 : 10,
                y: theme.chrome.shadow == .none ? 0 : 6
            )
    }
}

extension View {
    func themeChrome(_ theme: Theme, shadowed: Bool = true) -> some View {
        modifier(ThemeCardChrome(theme: theme, shadowed: shadowed))
    }
}

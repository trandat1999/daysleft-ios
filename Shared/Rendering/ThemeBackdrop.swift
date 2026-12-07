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
                theme.gradient
                if let imageData, let image = UIImage(data: imageData), theme.numberStyle != .polaroid {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                    LinearGradient(
                        colors: [.black.opacity(0.2), .black.opacity(0.55)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
        }
    }
}

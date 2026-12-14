import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum ShareFormat: String, Identifiable {
    case story
    case square

    var id: String { rawValue }

    var size: CGSize {
        switch self {
        case .story: CGSize(width: 1080, height: 1920)
        case .square: CGSize(width: 1080, height: 1080)
        }
    }

    var title: String {
        switch self {
        case .story: String(localized: "Share as story")
        case .square: String(localized: "Share as square")
        }
    }
}

struct ShareImage: Identifiable, Transferable {
    let id = UUID()
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { share in
            share.image.pngData() ?? Data()
        }
    }
}

@MainActor
enum ShareRenderer {
    static func image(
        snapshot: EventSnapshot,
        format: ShareFormat,
        theme: Theme,
        showsWatermark: Bool
    ) -> UIImage? {
        let layout: CountdownLayout = format == .story ? .story : .square
        let size = showsWatermark ? CGSize(width: format.size.width * 0.67, height: format.size.height * 0.67) : format.size
        let content = CountdownView(
            snapshot: snapshot,
            theme: theme,
            layout: layout,
            showsBranding: showsWatermark
        )
        .frame(width: size.width, height: size.height)
        .background {
            ThemeBackdrop(theme: theme, imageData: snapshot.backgroundImageData)
        }

        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: size.width, height: size.height)
        renderer.scale = showsWatermark ? 1 : 2
        return renderer.uiImage
    }
}

import UIKit

enum ImageCompressor {
    /// Widgets have a tight memory budget, so photos are resized before they are stored.
    static func jpegData(from data: Data, maxLongEdge: CGFloat = 1000, quality: CGFloat = 0.72) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longEdge = max(image.size.width, image.size.height)
        let scale = longEdge > maxLongEdge ? maxLongEdge / longEdge : 1
        let target = CGSize(width: max(image.size.width * scale, 1), height: max(image.size.height * scale, 1))
        let renderer = UIGraphicsImageRenderer(size: target)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return rendered.jpegData(compressionQuality: quality)
    }
}

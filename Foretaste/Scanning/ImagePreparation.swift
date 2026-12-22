import UIKit

/// Gets photos ready for the pipeline.
enum ImagePreparation {
    /// Draws the image upright (camera photos are often stored rotated) and
    /// scales it down so OCR and the model stay fast. Highlight boxes are
    /// computed on this exact image, so they line up when it's displayed.
    static func prepare(_ image: UIImage, maxDimension: CGFloat = 2400) -> CGImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxDimension / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return rendered.cgImage
    }
}

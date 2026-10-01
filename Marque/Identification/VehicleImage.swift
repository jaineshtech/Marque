import CoreImage
import CoreVideo
import UIKit

nonisolated enum VehicleImage {
    private static let context = CIContext(options: nil)
    private static let padding: CGFloat = 0.08

    /// Vision-normalized box (origin bottom-left) cropped from the upright buffer.
    static func crop(pixelBuffer: CVPixelBuffer, visionBox: CGRect) -> CVPixelBuffer? {
        var box = visionBox.insetBy(dx: -visionBox.width * padding, dy: -visionBox.height * padding)
        box.origin.x = max(0, min(box.origin.x, 0.95))
        box.origin.y = max(0, min(box.origin.y, 0.95))
        box.size.width = max(0.05, min(box.size.width, 1 - box.origin.x))
        box.size.height = max(0.05, min(box.size.height, 1 - box.origin.y))

        let image = CIImage(cvPixelBuffer: pixelBuffer)
        let extent = image.extent
        let cropRect = CGRect(
            x: box.origin.x * extent.width + extent.minX,
            y: box.origin.y * extent.height + extent.minY,
            width: box.width * extent.width,
            height: box.height * extent.height
        ).integral.intersection(extent)

        guard !cropRect.isNull, cropRect.width > 8, cropRect.height > 8 else { return nil }

        let cropped = image.cropped(to: cropRect)
            .transformed(by: CGAffineTransform(translationX: -cropRect.minX, y: -cropRect.minY))
        return render(cropped)
    }

    /// JPEG of the vehicle crop, longest side capped so the upload stays small.
    static func jpeg(pixelBuffer: CVPixelBuffer, visionBox: CGRect, maxSide: CGFloat = 768) -> Data? {
        guard let cropped = crop(pixelBuffer: pixelBuffer, visionBox: visionBox) else { return nil }
        var image = CIImage(cvPixelBuffer: cropped)
        let longest = max(image.extent.width, image.extent.height)
        if longest > maxSide, longest > 0 {
            let scale = maxSide / longest
            image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        }
        guard let cgImage = context.createCGImage(image, from: image.extent) else { return nil }
        return UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.72)
    }

    private static func render(_ image: CIImage) -> CVPixelBuffer? {
        let width = max(Int(image.extent.width.rounded()), 1)
        let height = max(Int(image.extent.height.rounded()), 1)
        var buffer: CVPixelBuffer?
        let attrs: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
        ]
        CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32BGRA,
            attrs as CFDictionary,
            &buffer
        )
        guard let buffer else { return nil }
        context.render(image, to: buffer)
        return buffer
    }
}

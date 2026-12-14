import CoreImage
import CoreImage.CIFilterBuiltins
import Photos
import UIKit

enum PhotoSaveError: LocalizedError {
    case permissionDenied
    case encodingFailed
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return LocalizationManager.shared.t("PhotoPermDeniedMsg")
        case .encodingFailed:
            return "Failed to encode JPEG image."
        case .saveFailed(let detail):
            return detail
        }
    }
}

enum ImageStudioProcessor {
    private static let ciContext = CIContext(options: [
        .useSoftwareRenderer: false,
        .highQualityDownsample: true
    ])

    /// Renders a source wallpaper into the target hardware canvas aspect ratio, applying horizontal framing pan,
    /// edge-clamped CoreImage Gaussian frosted-glass blur, and contrast dimming.
    /// - Parameters:
    ///   - source: Master UIImage (1080x1920 portrait or 3840x2160 4K UHD).
    ///   - adjustments: User-selected canvas mode, pan (-1...+1), blur (0...28), and dim (0...0.55).
    ///   - maxPreviewDimension: Optional cap (e.g. 960px) for real-time 60fps interactive preview sliders. Pass `nil` for full point-to-point export.
    static func renderWallpaper(
        source: UIImage,
        adjustments: StudioAdjustments,
        maxPreviewDimension: CGFloat? = nil
    ) -> UIImage {
        let normalized = normalizedUpImage(source)
        guard let cgSource = normalized.cgImage else {
            return source
        }

        let srcWidth = CGFloat(cgSource.width)
        let srcHeight = CGFloat(cgSource.height)
        guard srcWidth > 1, srcHeight > 1 else {
            return source
        }

        let fullTarget = adjustments.canvasMode.targetPixelSize
        let targetAspect = fullTarget.width / fullTarget.height
        let srcAspect = srcWidth / srcHeight

        // Compute aspect-fill crop rect in CGImage top-left pixel coordinates
        let cropRect: CGRect
        let clampedPan = CGFloat(min(max(adjustments.horizontalPan, -1.0), 1.0))

        if srcAspect > targetAspect {
            // Source is wider than target canvas -> pan horizontally
            let cropW = srcHeight * targetAspect
            let maxOffsetX = max(0, (srcWidth - cropW) * 0.5)
            let centerX = srcWidth * 0.5 + clampedPan * maxOffsetX
            let originX = min(max(0, centerX - cropW * 0.5), srcWidth - cropW)
            cropRect = CGRect(x: originX, y: 0, width: cropW, height: srcHeight)
        } else {
            // Source is taller/narrower than target canvas -> pan vertically using the same slider smoothly
            let cropH = srcWidth / targetAspect
            let maxOffsetY = max(0, (srcHeight - cropH) * 0.5)
            let centerY = srcHeight * 0.5 + clampedPan * maxOffsetY
            let originY = min(max(0, centerY - cropH * 0.5), srcHeight - cropH)
            cropRect = CGRect(x: 0, y: originY, width: srcWidth, height: cropH)
        }

        let integralCrop = cropRect.integral.intersection(CGRect(x: 0, y: 0, width: srcWidth, height: srcHeight))
        let croppedCG = cgSource.cropping(to: integralCrop) ?? cgSource

        // Determine output pixel dimensions (exact hardware pixels for export, or capped for live UI preview)
        let outputSize: CGSize
        if let cap = maxPreviewDimension, cap > 64 {
            let maxSide = max(fullTarget.width, fullTarget.height)
            if maxSide > cap {
                let ratio = cap / maxSide
                outputSize = CGSize(
                    width: max(1, round(fullTarget.width * ratio)),
                    height: max(1, round(fullTarget.height * ratio))
                )
            } else {
                outputSize = fullTarget
            }
        } else {
            outputSize = fullTarget
        }

        // First scale cropped image cleanly to outputSize
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true

        let scaledImage = UIGraphicsImageRenderer(size: outputSize, format: format).image { _ in
            UIImage(cgImage: croppedCG).draw(in: CGRect(origin: .zero, size: outputSize))
        }

        var workingCG = scaledImage.cgImage ?? croppedCG

        // Apply edge-clamped CoreImage Gaussian blur when requested
        if adjustments.blurRadius > 0.15 {
            let ciInput = CIImage(cgImage: workingCG)
            let extent = ciInput.extent
            // Scale blur radius relative to reference 1290px width so preview & 4K export look identical
            let proportionalRadius = adjustments.blurRadius * Double(outputSize.width / 1290.0)
            let blurred = ciInput
                .clampedToExtent()
                .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: proportionalRadius])
                .cropped(to: extent)

            if let renderedCG = ciContext.createCGImage(blurred, from: extent) {
                workingCG = renderedCG
            }
        }

        // Composite final image + optional dark contrast dimming overlay
        let clampedDim = CGFloat(min(max(adjustments.dimAmount, 0.0), 0.75))
        if clampedDim <= 0.005 {
            return UIImage(cgImage: workingCG, scale: 1.0, orientation: .up)
        }

        return UIGraphicsImageRenderer(size: outputSize, format: format).image { ctx in
            let rect = CGRect(origin: .zero, size: outputSize)
            UIImage(cgImage: workingCG).draw(in: rect)
            UIColor.black.withAlphaComponent(clampedDim).setFill()
            ctx.fill(rect)
        }
    }

    private static func normalizedUpImage(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up, image.cgImage != nil {
            return image
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let pixelSize = CGSize(
            width: max(1, image.size.width * image.scale),
            height: max(1, image.size.height * image.scale)
        )
        return UIGraphicsImageRenderer(size: pixelSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: pixelSize))
        }
    }
}

enum PhotoLibrarySaver {
    /// Saves a rendered wallpaper image into the user's iOS Photos library using write-only (.addOnly) permission.
    static func saveImageToPhotos(_ image: UIImage) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw PhotoSaveError.permissionDenied
        }

        guard let jpegData = image.jpegData(compressionQuality: 0.95) else {
            throw PhotoSaveError.encodingFailed
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                let creationRequest = PHAssetCreationRequest.forAsset()
                creationRequest.addResource(with: .photo, data: jpegData, options: nil)
            }, completionHandler: { success, error in
                if success {
                    continuation.resume(returning: ())
                } else {
                    let message = error?.localizedDescription ?? "Unable to save image to Photos."
                    continuation.resume(throwing: PhotoSaveError.saveFailed(message))
                }
            })
        }
    }
}

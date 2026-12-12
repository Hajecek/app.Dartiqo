import AVFoundation
import ImageIO
import UIKit

/// Umístění fotky na plátně Story 1080×1920.
nonisolated struct StoryPhotoFraming: Equatable, Sendable {
    static let canvas = CGSize(width: 1080, height: 1920)
    static let zoomRange: ClosedRange<Double> = 1...4

    /// 1–4, 1 = fotka přesně vyplní plátno (aspect fill).
    var zoom: Double = 1
    /// Posun středu fotky v bodech plátna.
    var offset: CGSize = .zero

    /// Velikost fotky na plátně při daném zoomu.
    private func drawSize(imageSize: CGSize, zoom: Double) -> CGSize {
        let w = max(imageSize.width, 1), h = max(imageSize.height, 1)
        let base = max(Self.canvas.width / w, Self.canvas.height / h) * zoom
        return CGSize(width: w * base, height: h * base)
    }

    /// Omezí zoom na 1–4 a offset tak, aby fotka plátno vždy celé pokryla.
    func clamped(imageSize: CGSize) -> StoryPhotoFraming {
        let zoom = min(max(self.zoom, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        let size = drawSize(imageSize: imageSize, zoom: zoom)
        let maxX = max(0, (size.width - Self.canvas.width) / 2)
        let maxY = max(0, (size.height - Self.canvas.height) / 2)
        return StoryPhotoFraming(
            zoom: zoom,
            offset: CGSize(width: min(max(offset.width, -maxX), maxX), height: min(max(offset.height, -maxY), maxY))
        )
    }

    /// Obdélník fotky v souřadnicích plátna 1080×1920 (kam se fotka nakreslí).
    func drawRect(imageSize: CGSize) -> CGRect {
        let size = drawSize(imageSize: imageSize, zoom: zoom)
        return CGRect(
            x: (Self.canvas.width - size.width) / 2 + offset.width,
            y: (Self.canvas.height - size.height) / 2 + offset.height,
            width: size.width,
            height: size.height
        )
    }
}

/// Příprava médií Story mimo hlavní vlákno: ořez fotky na plátno a zkrácení videa na 15 s.
nonisolated enum StoryMediaPrep {
    enum Failure: Error, Equatable { case failed, tooBig }

    static let maxVideoSeconds: Double = 15

    /// Delší strana fotky v pixelech: dvojnásobek výšky plátna stačí na ořez i přiblížení,
    /// 24–48 Mpx fotka by v paměti zabrala stovky MB.
    static let maxPhotoPixels: CGFloat = 3840

    /// Fotka z galerie zmenšená už při dekódování (ImageIO), s otočením podle EXIF. nil = nejde přečíst.
    @concurrent static func downsampledPhoto(_ data: Data) async -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPhotoPixels
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    /// Fotka z kamery (už dekódovaná) zmenšená na `maxPhotoPixels`; menší zůstane, jak je.
    @concurrent static func downsampled(_ image: UIImage) async -> UIImage {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let longest = max(pixels.width, pixels.height)
        guard longest > maxPhotoPixels else { return image }
        let factor = maxPhotoPixels / longest
        let target = CGSize(width: (pixels.width * factor).rounded(), height: (pixels.height * factor).rounded())
        return await image.byPreparingThumbnail(ofSize: target) ?? image
    }

    /// JPEG 1080×1920 (kvalita 0,85) s fotkou umístěnou podle `framing`.
    @concurrent static func photo(_ image: UIImage, framing: StoryPhotoFraming) async -> Data? {
        let framing = framing.clamped(imageSize: image.size)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: StoryPhotoFraming.canvas, format: format).image { _ in
            image.draw(in: framing.drawRect(imageSize: image.size))
        }
        return rendered.jpegData(compressionQuality: 0.85)
    }

    /// Prvních 15 s videa jako mp4, poster z 0 s, `durationMs = min(délka, 15 000)`.
    /// Zdrojový soubor smaže; výsledek zůstane v dočasné složce.
    @concurrent static func video(_ source: URL) async throws(Failure) -> SocialStoryDraftBackground {
        defer { try? FileManager.default.removeItem(at: source) }
        let asset = AVURLAsset(url: source)
        guard let duration = try? await asset.load(.duration) else { throw .failed }
        let seconds = duration.seconds
        guard seconds.isFinite, seconds > 0 else { throw .failed }

        let limited = min(seconds, maxVideoSeconds)
        let range = CMTimeRange(start: .zero, duration: CMTime(seconds: limited, preferredTimescale: 600))
        let output: URL
        do {
            output = try await SocialMediaPrep.export(asset, timeRange: range)
        } catch SocialMediaPrep.Failure.tooBig {
            throw .tooBig
        } catch {
            throw .failed
        }
        guard let poster = await SocialMediaPrep.poster(output, at: 0) else {
            try? FileManager.default.removeItem(at: output)
            throw .failed
        }
        return .video(output, durationMs: Int((limited * 1000).rounded()), poster: poster)
    }
}

import AVFoundation
import CoreImage
import ImageIO
import UIKit

/// Umístění fotky na plátně Story 1080×1920: přiblížení, posun a otočení kolem středu fotky.
/// Fotka může plátno vyplnit, nebo být menší (celá fotka); prázdné místo pak kryje rozmazaná kopie fotky.
nonisolated struct StoryPhotoFraming: Equatable, Sendable {
    static let canvas = CGSize(width: 1080, height: 1920)
    /// Nejvyšší přiblížení vůči „vyplnit“.
    static let maxZoomFactor: Double = 4

    /// 1 = neotočená fotka přesně vyplní plátno (aspect fill); méně = menší než plátno.
    var zoom: Double = 1
    /// Posun středu fotky v bodech plátna.
    var offset: CGSize = .zero
    /// Otočení ve stupních (po směru hodinových ručiček).
    var rotation: Double = 0

    private static func base(_ imageSize: CGSize) -> CGFloat {
        max(canvas.width / max(imageSize.width, 1), canvas.height / max(imageSize.height, 1))
    }

    /// Velikost fotky na plátně při daném zoomu (před otočením).
    private func drawSize(imageSize: CGSize, zoom: Double) -> CGSize {
        let base = Self.base(imageSize) * zoom
        return CGSize(width: max(imageSize.width, 1) * base, height: max(imageSize.height, 1) * base)
    }

    private var radians: Double { rotation * .pi / 180 }

    /// Zoom, při kterém otočená fotka celé plátno pokryje.
    func fillZoom(imageSize: CGSize) -> Double {
        let c = abs(cos(radians)), s = abs(sin(radians))
        let needW = Self.canvas.width * c + Self.canvas.height * s
        let needH = Self.canvas.width * s + Self.canvas.height * c
        let one = drawSize(imageSize: imageSize, zoom: 1)
        return max(needW / one.width, needH / one.height)
    }

    /// Zoom, při kterém je otočená fotka vidět celá.
    func fitZoom(imageSize: CGSize) -> Double {
        let c = abs(cos(radians)), s = abs(sin(radians))
        let one = drawSize(imageSize: imageSize, zoom: 1)
        let boxW = one.width * c + one.height * s
        let boxH = one.width * s + one.height * c
        return min(Self.canvas.width / boxW, Self.canvas.height / boxH)
    }

    /// Fotka plátno celé pokrývá (není vidět pozadí za ní).
    func fills(imageSize: CGSize) -> Bool { zoom >= fillZoom(imageSize: imageSize) - 0.0001 }

    /// Omezí zoom (od „celá fotka“ po 4× „vyplnit“) a posun: vyplňující fotka plátno pořád celé kryje,
    /// menší fotka zůstane celá na plátně.
    func clamped(imageSize: CGSize) -> StoryPhotoFraming {
        var out = self
        let fill = fillZoom(imageSize: imageSize)
        let fit = min(fitZoom(imageSize: imageSize), fill)
        out.zoom = min(max(zoom, fit), fill * Self.maxZoomFactor)
        let size = drawSize(imageSize: imageSize, zoom: out.zoom)
        let c = cos(radians), s = sin(radians)

        if out.zoom >= fill - 0.0001 {
            // Plátno v osách fotky: jeho obrys musí ležet uvnitř fotky.
            let needW = Self.canvas.width * abs(c) + Self.canvas.height * abs(s)
            let needH = Self.canvas.width * abs(s) + Self.canvas.height * abs(c)
            let x = offset.width * c + offset.height * s
            let y = -offset.width * s + offset.height * c
            let limitX = max(0, (size.width - needW) / 2)
            let limitY = max(0, (size.height - needH) / 2)
            let cx = min(max(x, -limitX), limitX)
            let cy = min(max(y, -limitY), limitY)
            out.offset = CGSize(width: cx * c - cy * s, height: cx * s + cy * c)
        } else {
            // Menší fotka: její obrys zůstane na plátně.
            let boxW = size.width * abs(c) + size.height * abs(s)
            let boxH = size.width * abs(s) + size.height * abs(c)
            let limitX = max(0, (Self.canvas.width - boxW) / 2)
            let limitY = max(0, (Self.canvas.height - boxH) / 2)
            out.offset = CGSize(width: min(max(offset.width, -limitX), limitX),
                                height: min(max(offset.height, -limitY), limitY))
        }
        return out
    }

    /// Obdélník neotočené fotky v souřadnicích plátna 1080×1920; otáčí se kolem jeho středu.
    func drawRect(imageSize: CGSize) -> CGRect {
        let size = drawSize(imageSize: imageSize, zoom: zoom)
        return CGRect(
            x: (Self.canvas.width - size.width) / 2 + offset.width,
            y: (Self.canvas.height - size.height) / 2 + offset.height,
            width: size.width,
            height: size.height
        )
    }

    /// Fotka vyplní plátno (při současném otočení).
    func filled(imageSize: CGSize) -> StoryPhotoFraming {
        var out = self
        out.zoom = fillZoom(imageSize: imageSize)
        out.offset = .zero
        return out.clamped(imageSize: imageSize)
    }

    /// Celá fotka na plátně (při současném otočení).
    func fitted(imageSize: CGSize) -> StoryPhotoFraming {
        var out = self
        out.zoom = fitZoom(imageSize: imageSize)
        out.offset = .zero
        return out.clamped(imageSize: imageSize)
    }

    /// O 90° dál; režim (vyplnit / celá fotka) zůstane.
    func rotatedQuarter(imageSize: CGSize) -> StoryPhotoFraming {
        let wasFilling = fills(imageSize: imageSize)
        var out = self
        out.rotation = ((rotation / 90).rounded() * 90 + 90).truncatingRemainder(dividingBy: 360)
        out.offset = .zero
        return wasFilling ? out.filled(imageSize: imageSize) : out.fitted(imageSize: imageSize)
    }
}

/// Rozmazaná kopie fotky za menší fotkou (v náhledu i ve výsledném JPEGu), otočená stejně jako fotka.
nonisolated enum StoryPhotoBackdrop {
    /// Velikost kopie (v bodech plátna), aby otočená pokryla celé plátno.
    static func coverSize(_ backdrop: CGSize, rotation: Double) -> CGSize {
        let radians = rotation * .pi / 180
        let c = abs(cos(radians)), s = abs(sin(radians))
        let canvas = StoryPhotoFraming.canvas
        let needW = canvas.width * c + canvas.height * s
        let needH = canvas.width * s + canvas.height * c
        let scale = max(needW / max(backdrop.width, 1), needH / max(backdrop.height, 1))
        return CGSize(width: backdrop.width * scale, height: backdrop.height * scale)
    }

    @concurrent static func make(_ image: UIImage) async -> UIImage? {
        let small = await image.byPreparingThumbnail(ofSize: CGSize(width: 180, height: 180 * image.size.height / max(image.size.width, 1))) ?? image
        guard let input = CIImage(image: small) else { return nil }
        let blurred = input.clampedToExtent().applyingGaussianBlur(sigma: 22).cropped(to: input.extent)
        let darkened = blurred.applyingFilter("CIColorControls", parameters: [kCIInputBrightnessKey: 0.02, kCIInputSaturationKey: 1.2])
        guard let cg = CIContext().createCGImage(darkened, from: input.extent) else { return nil }
        return UIImage(cgImage: cg)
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
        let backdrop = framing.fills(imageSize: image.size) ? nil : await StoryPhotoBackdrop.make(image)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let canvas = StoryPhotoFraming.canvas
        let rendered = UIGraphicsImageRenderer(size: canvas, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: canvas))
            let cg = context.cgContext
            if let backdrop {
                // Rozmazaná kopie otočená jako fotka pokryje plátno.
                let size = StoryPhotoBackdrop.coverSize(backdrop.size, rotation: framing.rotation)
                cg.saveGState()
                cg.translateBy(x: canvas.width / 2, y: canvas.height / 2)
                cg.rotate(by: framing.rotation * .pi / 180)
                backdrop.draw(in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
                cg.restoreGState()
            }
            let rect = framing.drawRect(imageSize: image.size)
            cg.translateBy(x: rect.midX, y: rect.midY)
            cg.rotate(by: framing.rotation * .pi / 180)
            image.draw(in: CGRect(x: -rect.width / 2, y: -rect.height / 2, width: rect.width, height: rect.height))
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

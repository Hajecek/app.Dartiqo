import CoreVideo
import Foundation
import ImageIO
import simd
@testable import Dartiqo

/// Ukázkové snímky z testovací části datasetu a body, které k nim síť dala při exportu
/// (`Tools/DartVision/export.py`). Testy podle nich hlídají, že síť přibalená v aplikaci počítá totéž.
nonisolated enum ModelFixtures {
    struct Sample: Decodable {
        struct Point: Decodable {
            var channel: Int
            var x: Double
            var y: Double
            var confidence: Double
        }
        var image: String
        /// Snímek terče před šipkou (jen u sítě na dvojici snímků).
        var reference: String?
        var points: [Point]
    }

    private final class Anchor {}

    static var bundle: Bundle { Bundle(for: Anchor.self) }

    /// Seznam ukázek `name`.json. Nil, když v testech nejsou.
    static func samples(_ name: String) -> [Sample]? {
        guard let url = bundle.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([Sample].self, from: data)
    }

    /// Snímek ukázky jako obraz BGRA o straně `side`, tak jak ho dostává síť.
    static func image(_ file: String, side: Int) -> CVPixelBuffer? {
        let name = (file as NSString).deletingPathExtension
        guard let url = bundle.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == side, image.height == side,
              let buffer = FrameWarp.empty(size: side) else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: side, height: side, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        return buffer
    }

    /// Snímek kamery (YCbCr, plný rozsah, BT.709) o rozměru `width` × `height`: šedá plocha a v ní `image`
    /// (BGRA) levým horním rohem na pixelu `origin`. Souřadnice `origin` musí být sudé (barva má poloviční rozlišení).
    static func cameraFrame(width: Int, height: Int, placing image: CVPixelBuffer, at origin: (x: Int, y: Int)) -> CVPixelBuffer? {
        var created: CVPixelBuffer?
        let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
        CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, attributes, &created)
        guard let frame = created else { return nil }
        CVBufferSetAttachment(frame, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, .shouldPropagate)
        CVPixelBufferLockBaseAddress(image, .readOnly)
        CVPixelBufferLockBaseAddress(frame, [])
        defer {
            CVPixelBufferUnlockBaseAddress(frame, [])
            CVPixelBufferUnlockBaseAddress(image, .readOnly)
        }
        guard let source = CVPixelBufferGetBaseAddress(image)?.assumingMemoryBound(to: UInt8.self),
              let luma = CVPixelBufferGetBaseAddressOfPlane(frame, 0)?.assumingMemoryBound(to: UInt8.self),
              let chroma = CVPixelBufferGetBaseAddressOfPlane(frame, 1)?.assumingMemoryBound(to: UInt8.self) else { return nil }
        let side = CVPixelBufferGetWidth(image), sourceRow = CVPixelBufferGetBytesPerRow(image)
        let lumaRow = CVPixelBufferGetBytesPerRowOfPlane(frame, 0), chromaRow = CVPixelBufferGetBytesPerRowOfPlane(frame, 1)
        func colour(_ column: Int, _ row: Int) -> SIMD3<Double> {
            let x = column - origin.x, y = row - origin.y
            guard x >= 0, y >= 0, x < side, y < side else { return SIMD3(repeating: 128) }
            let pixel = source + y * sourceRow + x * 4
            return SIMD3(Double(pixel[2]), Double(pixel[1]), Double(pixel[0]))
        }
        func brightness(_ rgb: SIMD3<Double>) -> Double { 0.2126 * rgb.x + 0.7152 * rgb.y + 0.0722 * rgb.z }
        for row in 0..<height {
            for column in 0..<width {
                luma[row * lumaRow + column] = UInt8(clamping: Int(brightness(colour(column, row)).rounded()))
            }
        }
        for row in 0..<(height / 2) {
            for column in 0..<(width / 2) {
                let rgb = (colour(column * 2, row * 2) + colour(column * 2 + 1, row * 2) + colour(column * 2, row * 2 + 1) + colour(column * 2 + 1, row * 2 + 1)) / 4
                let y = brightness(rgb)
                chroma[row * chromaRow + column * 2] = UInt8(clamping: Int(((rgb.z - y) / 1.8556 + 128).rounded()))
                chroma[row * chromaRow + column * 2 + 1] = UInt8(clamping: Int(((rgb.x - y) / 1.5748 + 128).rounded()))
            }
        }
        return frame
    }
}

import CoreVideo
import Foundation
import simd

/// Převzorkování snímku kamery (YCbCr) do čtvercového barevného obrazu pro neuronovou síť.
nonisolated enum FrameWarp {
    /// Roviny obrazu z kamery: jas v plném rozlišení a prokládané Cb, Cr v polovičním.
    struct Planes {
        var luma: UnsafePointer<UInt8>
        var lumaRowBytes: Int
        var width: Int
        var height: Int
        var chroma: UnsafePointer<UInt8>
        var chromaRowBytes: Int
        var chromaWidth: Int
        var chromaHeight: Int
        /// Převod barev podle BT.709 (HD video). Jinak BT.601.
        var wideMatrix = true
    }

    /// Vyplní `output` (BGRA, `size` × `size`). `toImage` převádí souřadnici výstupu (celé číslo je střed pixelu)
    /// na obraz kamery (0…1). Co padne mimo snímek, je černé. S `clipRadius` je černé i všechno dál od středu výstupu.
    static func render(
        _ planes: Planes, toImage: [Double], size: Int, clipRadius: Double? = nil,
        into output: UnsafeMutablePointer<UInt8>, rowBytes: Int
    ) {
        guard toImage.count == 9, size > 0, planes.width > 1, planes.height > 1 else { return }
        let width = Double(planes.width), height = Double(planes.height)
        // Výstup → pixely zdroje.
        let m = PlaneFit.multiply([width, 0, 0, 0, height, 0, 0, 0, 1], toImage)
        let limit = clipRadius.map { $0 * $0 } ?? .infinity
        let middle = Double(size) / 2
        // Koeficienty v šestnáctibitové pevné čárce.
        let crToR = planes.wideMatrix ? 103_206 : 91_881
        let cbToG = planes.wideMatrix ? 12_276 : 22_553
        let crToG = planes.wideMatrix ? 30_679 : 46_802
        let cbToB = planes.wideMatrix ? 121_609 : 116_130
        let maxX = Double(planes.width - 1), maxY = Double(planes.height - 1)
        for row in 0..<size {
            let oy = Double(row)
            let line = output + row * rowBytes
            for column in 0..<size {
                let ox = Double(column)
                let pixel = line + column * 4
                pixel[0] = 0; pixel[1] = 0; pixel[2] = 0; pixel[3] = 255
                let dx = ox - middle, dy = oy - middle
                guard dx * dx + dy * dy <= limit else { continue }
                let w = m[6] * ox + m[7] * oy + m[8]
                guard abs(w) > 1e-9 else { continue }
                let fx = (m[0] * ox + m[1] * oy + m[2]) / w - 0.5
                let fy = (m[3] * ox + m[4] * oy + m[5]) / w - 0.5
                guard fx >= 0, fy >= 0, fx < maxX, fy < maxY else { continue }
                let x0 = Int(fx), y0 = Int(fy)
                let ax = Int((fx - Double(x0)) * 256), ay = Int((fy - Double(y0)) * 256)
                let top = planes.luma + y0 * planes.lumaRowBytes + x0
                let bottom = top + planes.lumaRowBytes
                let upper = Int(top[0]) * (256 - ax) + Int(top[1]) * ax
                let lower = Int(bottom[0]) * (256 - ax) + Int(bottom[1]) * ax
                let y = (upper * (256 - ay) + lower * ay) >> 16
                let cx = min(planes.chromaWidth - 1, x0 / 2), cy = min(planes.chromaHeight - 1, y0 / 2)
                let tone = planes.chroma + cy * planes.chromaRowBytes + cx * 2
                let cb = Int(tone[0]) - 128, cr = Int(tone[1]) - 128
                pixel[0] = UInt8(clamping: y + (cbToB * cb) >> 16)
                pixel[1] = UInt8(clamping: y - (cbToG * cb + crToG * cr) >> 16)
                pixel[2] = UInt8(clamping: y + (crToR * cr) >> 16)
            }
        }
    }

    /// Obraz pro síť ze snímku kamery. Nil, když snímek není ve formátu YCbCr.
    static func pixelBuffer(from frame: CVPixelBuffer, toImage: [Double], size: Int, clipRadius: Double? = nil) -> CVPixelBuffer? {
        let format = CVPixelBufferGetPixelFormatType(frame)
        guard format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
              CVPixelBufferGetPlaneCount(frame) >= 2, let target = empty(size: size) else { return nil }
        CVPixelBufferLockBaseAddress(frame, .readOnly)
        CVPixelBufferLockBaseAddress(target, [])
        defer {
            CVPixelBufferUnlockBaseAddress(target, [])
            CVPixelBufferUnlockBaseAddress(frame, .readOnly)
        }
        guard let luma = CVPixelBufferGetBaseAddressOfPlane(frame, 0), let chroma = CVPixelBufferGetBaseAddressOfPlane(frame, 1),
              let output = CVPixelBufferGetBaseAddress(target) else { return nil }
        let matrix = CVBufferCopyAttachment(frame, kCVImageBufferYCbCrMatrixKey, nil) as? String
        let planes = Planes(
            luma: luma.assumingMemoryBound(to: UInt8.self),
            lumaRowBytes: CVPixelBufferGetBytesPerRowOfPlane(frame, 0),
            width: CVPixelBufferGetWidthOfPlane(frame, 0),
            height: CVPixelBufferGetHeightOfPlane(frame, 0),
            chroma: chroma.assumingMemoryBound(to: UInt8.self),
            chromaRowBytes: CVPixelBufferGetBytesPerRowOfPlane(frame, 1),
            chromaWidth: CVPixelBufferGetWidthOfPlane(frame, 1),
            chromaHeight: CVPixelBufferGetHeightOfPlane(frame, 1),
            wideMatrix: matrix != (kCVImageBufferYCbCrMatrix_ITU_R_601_4 as String)
        )
        render(
            planes, toImage: toImage, size: size, clipRadius: clipRadius,
            into: output.assumingMemoryBound(to: UInt8.self), rowBytes: CVPixelBufferGetBytesPerRow(target)
        )
        return target
    }

    /// Prázdný obraz BGRA.
    static func empty(size: Int) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
        CVPixelBufferCreate(kCFAllocatorDefault, size, size, kCVPixelFormatType_32BGRA, attributes, &buffer)
        return buffer
    }
}

/// Barevný obraz terče narovnaný do pohledu shora: čtverec ±`reach` poloměrů kolem bullu, 20 nahoře.
/// Síť na hroty se učila na stejně narovnaných snímcích, takže terč v něm vypadá pokaždé stejně,
/// ať telefon stojí kdekoli. Za fyzickým okrajem terče je černo.
nonisolated enum BoardImage {
    /// Strana obrazu v pixelech. Asi 0,7 mm na pixel.
    static let size = 640
    static let reach = BoardGrid.reach
    /// Fyzický okraj terče v poloměrech doublu (průměr 451 mm proti 340 mm). Dál síť nic nevidí.
    static let visible = 1.32

    private static let scale = Double(size) / (2 * reach)

    /// Bod desky pro souřadnici v obrazu. Celé číslo je střed pixelu, stejně jako při tréninku sítě.
    static func board(_ pixel: SIMD2<Double>) -> SIMD2<Double> {
        (pixel - SIMD2(repeating: Double(size) / 2)) / scale
    }

    static func pixel(_ board: SIMD2<Double>) -> SIMD2<Double> {
        board * scale + SIMD2(repeating: Double(size) / 2)
    }

    /// Souřadnice obrazu → obraz kamery (0…1) přes mapu deska → obraz kamery.
    static func toImage(camera: [Double]) -> [Double] {
        PlaneFit.multiply(camera, [1 / scale, 0, -reach, 0, 1 / scale, -reach, 0, 0, 1])
    }

    /// Narovná terč do `output` (BGRA, `size` × `size`). `camera` je mapa deska → obraz kamery (0…1).
    static func render(_ planes: FrameWarp.Planes, camera: [Double], into output: UnsafeMutablePointer<UInt8>, rowBytes: Int) {
        guard camera.count == 9 else { return }
        FrameWarp.render(planes, toImage: toImage(camera: camera), size: size, clipRadius: visible * scale, into: output, rowBytes: rowBytes)
    }

    /// Narovnaný terč ze snímku kamery jako obraz pro síť.
    static func pixelBuffer(from frame: CVPixelBuffer, camera: [Double]) -> CVPixelBuffer? {
        guard camera.count == 9 else { return nil }
        return FrameWarp.pixelBuffer(from: frame, toImage: toImage(camera: camera), size: size, clipRadius: visible * scale)
    }
}

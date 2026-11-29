import CoreGraphics
import Foundation
import simd

nonisolated enum CalibrationDemo {}

extension CalibrationDemo {
    /// Spuštění s `-calibrationDemo` v ladicím buildu otevře rovnou kalibraci nad vykresleným terčem.
    static var isOn: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-calibrationDemo")
        #else
        false
        #endif
    }
}

#if DEBUG

/// Vykreslený terč místo kamery v simulátoru. Jen pro ladění vzhledu kalibrace.
extension CalibrationDemo {
    static let width = 720
    static let height = 1280

    /// Mírně šikmý terč: deska → obraz v pixelech.
    static let matrix: [Double] = {
        let radius = 255.0
        let angle = 3.0 * .pi / 180
        return [cos(angle) * radius, -sin(angle) * radius, 360, sin(angle) * radius, cos(angle) * radius, 640, 0.06, -0.04, 1]
    }()

    struct Frame {
        var image: CGImage
        var chroma: ChromaImage
    }

    static let frame: Frame? = render()

    private static func render() -> Frame? {
        guard let inverse = PlaneFit.invert(matrix) else { return nil }
        var rgba = [UInt8](repeating: 255, count: width * height * 4)
        let step = 2
        let chromaWidth = width / step, chromaHeight = height / step
        var cb = [UInt8](repeating: 128, count: chromaWidth * chromaHeight)
        var cr = [UInt8](repeating: 128, count: chromaWidth * chromaHeight)
        for y in 0..<height {
            for x in 0..<width {
                var color: (Double, Double, Double) = (86 + Double((x * 7 + y * 3) % 9), 84, 80)
                if let board = PlaneFit.project(inverse, SIMD2(Double(x) + 0.5, Double(y) + 0.5)) {
                    color = paint(board)
                }
                let offset = (y * width + x) * 4
                rgba[offset] = UInt8(color.0)
                rgba[offset + 1] = UInt8(color.1)
                rgba[offset + 2] = UInt8(color.2)
                if x % step == 0, y % step == 0, x / step < chromaWidth, y / step < chromaHeight {
                    let index = (y / step) * chromaWidth + x / step
                    cb[index] = UInt8(max(0, min(255, 128 - 0.1687 * color.0 - 0.3313 * color.1 + 0.5 * color.2)))
                    cr[index] = UInt8(max(0, min(255, 128 + 0.5 * color.0 - 0.4187 * color.1 - 0.0813 * color.2)))
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(rgba) as CFData),
              let image = CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }
        return Frame(image: image, chroma: ChromaImage(width: chromaWidth, height: chromaHeight, cb: cb, cr: cr))
    }

    private static func paint(_ board: SIMD2<Double>) -> (Double, Double, Double) {
        let r = simd_length(board)
        if r > 1.32 { return (86, 84, 80) }
        if r > 1 { return (22, 22, 22) }
        if r <= BoardGeometry.innerBull { return (200, 30, 38) }
        if r <= BoardGeometry.outerBull { return (20, 130, 60) }
        var angle = atan2(board.y, board.x) + .pi / 2 + .pi / 20
        angle = angle.truncatingRemainder(dividingBy: 2 * .pi)
        if angle < 0 { angle += 2 * .pi }
        let even = Int(angle / (.pi / 10)) % 2 == 0
        let ring = (BoardGeometry.tripleInner...BoardGeometry.tripleOuter).contains(r) || r >= BoardGeometry.doubleInner
        if ring { return even ? (200, 30, 38) : (20, 130, 60) }
        return even ? (28, 28, 28) : (232, 216, 178)
    }
}
#endif


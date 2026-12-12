import CoreGraphics
import Foundation

/// Čistá logika gest vrstvy v builderu: posun, přitažení ke středu, zvětšení, otočení a koš.
nonisolated enum StoryLayerTransform {
    /// Vzdálenost od středu (podíl plátna), ve které se vrstva přitáhne na 0.5.
    static let snapDistance = 0.015
    static let minScale = 0.3
    static let maxScale = 4.0
    /// Poloměr koše v bodech obrazovky, ve kterém puštění vrstvu smaže.
    static let trashRadius: CGFloat = 44

    /// Posun v bodech obrazovky převedený na podíly plátna, omezený na 0…1, s přitažením na 0.5.
    static func moved(x: Double, y: Double, by translation: CGSize, canvas: CGSize) -> (x: Double, y: Double, snapX: Bool, snapY: Bool) {
        let width = max(Double(canvas.width), 1)
        let height = max(Double(canvas.height), 1)
        let (newX, snapX) = snapped(clamp(x + Double(translation.width) / width))
        let (newY, snapY) = snapped(clamp(y + Double(translation.height) / height))
        return (newX, newY, snapX, snapY)
    }

    static func scaled(_ scale: Double, by magnification: Double) -> Double {
        min(max(scale * magnification, minScale), maxScale)
    }

    /// Otočení v radiánech, normalizované do (-π, π].
    static func rotated(_ rotation: Double, by delta: Double) -> Double {
        var angle = (rotation + delta).truncatingRemainder(dividingBy: 2 * .pi)
        if angle > .pi { angle -= 2 * .pi }
        if angle <= -.pi { angle += 2 * .pi }
        return angle
    }

    static func isOverTrash(_ point: CGPoint, trashCenter: CGPoint) -> Bool {
        hypot(point.x - trashCenter.x, point.y - trashCenter.y) <= trashRadius
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }

    private static func snapped(_ value: Double) -> (Double, Bool) {
        abs(value - 0.5) <= snapDistance ? (0.5, true) : (value, false)
    }
}

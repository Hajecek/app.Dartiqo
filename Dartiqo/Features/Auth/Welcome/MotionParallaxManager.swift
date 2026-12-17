import CoreGraphics
import CoreMotion
import Observation

/// Náklon telefonu pro parallax a odlesky loga. Hodnoty jsou -1…1 vůči poloze při spuštění
/// a plynule vyhlazené. Na simulátoru i bez senzoru zůstává nula.
@Observable
final class MotionParallaxManager {
    /// width = náklon do stran (roll), height = dopředu a dozadu (pitch).
    private(set) var tilt: CGSize = .zero

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var reference: CMAttitude?
    /// Náklon, při kterém je hodnota na maximu (v radiánech).
    @ObservationIgnored private let limit = 0.35

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        reference = nil
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let attitude = motion?.attitude.copy() as? CMAttitude else { return }
            MainActor.assumeIsolated { self?.apply(attitude) }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        reference = nil
        tilt = .zero
    }

    private func apply(_ attitude: CMAttitude) {
        guard let reference else {
            self.reference = attitude
            return
        }
        attitude.multiply(byInverseOf: reference)
        let x = max(-1, min(1, attitude.roll / limit))
        let y = max(-1, min(1, attitude.pitch / limit))
        tilt = CGSize(
            width: tilt.width + (x - tilt.width) * 0.12,
            height: tilt.height + (y - tilt.height) * 0.12
        )
    }
}

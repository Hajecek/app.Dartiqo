import Foundation
import Observation

/// Časování intro sekvence úvodní obrazovky. Všechny fáze se počítají z jednoho začátku,
/// takže pozadí, kruhy, logo, nadpis i tlačítka na sebe přesně navazují.
@Observable
final class WelcomeAnimationController {
    enum Phase {
        case background, rings, logo, title, buttons

        /// Okno fáze v sekundách od otevření obrazovky.
        var window: (start: Double, end: Double) {
            switch self {
            case .background: (0, 0.4)
            case .rings: (0.4, 0.9)
            case .logo: (0.6, 1.4)
            case .title: (1.0, 1.6)
            case .buttons: (1.4, 2.0)
            }
        }
    }

    /// Kdy je intro celé hotové.
    static let duration = 2.0

    private(set) var start: Date?

    func begin(at date: Date = .now) {
        if start == nil { start = date }
    }

    /// Sekundy od začátku intra. Nepřetržitě roste, ambientní animace z něj počítají pohyb bez restartu.
    func elapsed(at date: Date) -> Double {
        guard let start else { return 0 }
        return max(0, date.timeIntervalSince(start))
    }

    /// Průběh fáze 0–1 se zpomalením na konci.
    func progress(_ phase: Phase, at date: Date) -> Double {
        guard start != nil else { return 0 }
        let window = phase.window
        let x = min(max((elapsed(at: date) - window.start) / (window.end - window.start), 0), 1)
        return 1 - pow(1 - x, 3)
    }
}

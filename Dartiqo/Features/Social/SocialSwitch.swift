import SwiftUI
import UIKit

/// Přepínač mezi Dartiqo a sociální sítí Dartiqo.
/// Přepíná se kulatým tlačítkem vpravo od spodní lišty (Social v Dartiqo, Dartiqo v Social):
/// vlna jako po přidání příspěvku odnese jednu stranu a odkryje druhou.
@Observable
final class SocialSwitch {
    enum Side { case home, social }

    /// 0 = Dartiqo, 1 = sociální síť.
    var progress: CGFloat = 0
    /// Sociální síť je otevřená (nebo se do ní právě jede).
    private(set) var isOpen = false
    /// Přechod běží, obrazovky na klepnutí nereagují.
    private(set) var moving = false
    /// Střed tlačítka na obrazovce (globálně). Odtud se sociální síť rozbalí a sem se zase stáhne.
    var buttonCenter: CGPoint?

    init() {
        #if DEBUG
        // Jen pro ladění animace: zastaví přechod v dané fázi (SOCIAL_PROGRESS=0.4).
        if let raw = ProcessInfo.processInfo.environment["SOCIAL_PROGRESS"], let value = Double(raw) {
            progress = value
            moving = true
        }
        #endif
    }

    func toggle() { set(open: !isOpen) }

    /// Přepne na Dartiqo nebo na sociální síť jako po přidání příspěvku: vlna vyrazí od poslední
    /// položky lišty, odnese snímek obrazovky a odkryje druhou stranu, živou pod sebou.
    func set(open: Bool) {
        guard open != isOpen else { return }
        // Vlna si nejdřív vyfotí, co je vidět; když už jiná běží, nepřepíná se.
        guard SocialSentWave.play(from: Self.barButtonFrame(), kind: .flip) else { return }
        isOpen = open
        var quiet = Transaction(animation: nil)
        quiet.disablesAnimations = true
        withTransaction(quiet) { progress = open ? 1 : 0 }
    }

    /// Poslední položka spodní lišty (Social v Dartiqo, Dartiqo v Social) v souřadnicích okna.
    /// Systém její rámeček nedává, poloha odpovídá plovoucí liště iOS 26+.
    /// Na iPadu je lišta nahoře uprostřed a Social je její poslední položka.
    private static func barButtonFrame() -> CGRect {
        let window = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first
        let bounds = window?.bounds ?? CGRect(x: 0, y: 0, width: 402, height: 874)
        let size: CGFloat = 62
        if let window, window.traitCollection.userInterfaceIdiom == .pad, window.traitCollection.horizontalSizeClass == .regular {
            return CGRect(x: bounds.midX + 130 - size / 2, y: window.safeAreaInsets.top + 30 - size / 2, width: size, height: size)
        }
        return CGRect(x: bounds.maxX - 68 - size / 2, y: bounds.maxY - 52 - size / 2, width: size, height: size)
    }
}

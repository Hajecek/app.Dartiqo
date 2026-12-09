import SwiftUI
import UIKit

/// Přepínač mezi Dartiqo a sociální sítí Dartiqo.
/// Přepíná se tlačítkem v horní liště vedle loga. Sociální síť se rozbalí jako kruh přímo z tlačítka
/// a Dartiqo za ní ustoupí do hloubky. Zpátky se kruh stáhne do stejného tlačítka.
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

    private var animationID = 0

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

    /// Přepne na Dartiqo nebo na sociální síť. Jde to i uprostřed přechodu, pružina se jen otočí.
    func set(open: Bool) {
        guard open != isOpen else { return }
        animationID += 1
        let id = animationID
        isOpen = open
        moving = true
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.spring(response: 0.58, dampingFraction: 0.9)) {
            progress = open ? 1 : 0
        } completion: { [weak self] in
            guard let self, self.animationID == id else { return }
            self.moving = false
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.6)
        }
    }
}

/// Tlačítko do horní lišty vedle loga: na Dartiqo otevře sociální síť, na sociální síti vrátí do Dartiqo.
struct SocialSwitchButton: View {
    @Environment(SocialSwitch.self) private var social
    /// Na které obrazovce tlačítko je.
    var side: SocialSwitch.Side = .home

    var body: some View {
        Button { social.set(open: side == .home) } label: {
            Image(systemName: side == .home ? "person.2.fill" : "target")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .buttonStyle(.plain)
        .onGeometryChange(for: CGPoint.self) { proxy in
            let frame = proxy.frame(in: .global)
            return CGPoint(x: frame.midX, y: frame.midY)
        } action: { center in
            // Tlačítko je na obou obrazovkách na stejném místě, stačí poloha z té, která je zrovna vidět.
            if !social.moving && social.isOpen == (side == .social) { social.buttonCenter = center }
        }
        .accessibilityLabel(side == .home ? "Dartiqo Social" : "Zpět do Dartiqo")
    }
}

import SwiftUI

/// Stav mé zprávy. Bez připojení ho chat ukazuje pod zprávou (oranžové hodiny a text);
/// ostatní stavy jsou schované a odkryje je tah zprávy doleva (`SocialChatRevealBubble`).
struct SocialChatDeliveryStatus: View {
    enum State: Equatable { case sending, waiting, sent, read }

    var state: State

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "clock.fill")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 14, height: 14)
                .background(.orange, in: .circle)
                .symbolEffect(.pulse, options: .repeating)
            Text(Self.title(state))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.orange)
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.title(state))
    }

    static func title(_ state: State) -> String {
        switch state {
        case .sending: return "Odesílá se"
        case .waiting: return "Čeká na připojení"
        case .sent: return "Odesláno"
        case .read: return "Přečteno"
        }
    }
}

/// Jedna bublinka vedle mé zprávy, když ji táhnu doleva. Hladina v ní stoupá s tahem (`reveal` 0…1)
/// až k výšce podle stavu: odesílá se = část (u fotky a videa podle nahrávání), odesláno = plná bílá,
/// přečteno = plná žlutá, která na konci tahu poskočí.
struct SocialChatRevealBubble: View {
    var state: SocialChatDeliveryStatus.State
    var progress: Double?
    var reveal: CGFloat

    static let size: CGFloat = 18

    var body: some View {
        let full = reveal >= 1
        Circle()
            .fill(tint.opacity(0.12))
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(tint)
                    .frame(height: Self.size * target * reveal)
            }
            .clipShape(Circle())
            .overlay(Circle().stroke(tint, lineWidth: 1.4))
            .frame(width: Self.size, height: Self.size)
            .scaleEffect(0.5 + 0.5 * reveal)
            .scaleEffect(full && state == .read ? 1.15 : 1)
            .opacity(Double(min(1, reveal * 1.6)))
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: full)
            .animation(.easeOut(duration: 0.3), value: progress)
    }

    /// Do jaké výšky se bublinka při plném tahu vyplní.
    private var target: CGFloat {
        switch state {
        case .sending: return progress.map { 0.15 + 0.5 * CGFloat($0) } ?? 0.4
        case .sent, .read: return 1
        case .waiting: return 0
        }
    }

    private var tint: Color {
        state == .read ? Theme.brand : .white.opacity(0.75)
    }
}

/// Lišta nad polem: bez internetu, nebo když zprávy ještě čekají na odeslání.
struct SocialChatOfflineBar: View {
    var online: Bool
    var waiting: Int

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: online ? "arrow.triangle.2.circlepath" : "wifi.slash")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.orange)
                .symbolEffect(.pulse, options: .repeating, isActive: !online)
                .symbolEffect(.rotate, options: .repeating, isActive: online)
            VStack(alignment: .leading, spacing: 1) {
                Text(online ? "Odesílám čekající zprávy…" : "Nejsi připojený k internetu")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.orange.opacity(0.14), in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.orange.opacity(0.3), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        switch waiting {
        case 0: return "Zprávy se odešlou, až se připojíš."
        case 1: return "1 zpráva čeká a odešle se sama."
        case 2...4: return "\(waiting) zprávy čekají a odešlou se samy."
        default: return "\(waiting) zpráv čeká a odešle se samo."
        }
    }
}

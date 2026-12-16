import SwiftUI

/// Stav mé zprávy pod bublinou: dvě malé bublinky, které se postupně plní.
/// Odesílá se = první se plní (u fotky a videa podle nahrávání), odesláno = první plná,
/// přečteno = vyplní se i druhá a obě zežloutnou. Bez připojení: oranžové hodiny s textem.
struct SocialChatDeliveryStatus: View {
    enum State: Equatable { case sending, waiting, sent, read }

    var state: State
    /// Průběh nahrávání přílohy (0…1), jen při odesílání.
    var progress: Double? = nil

    var body: some View {
        Group {
            if state == .waiting {
                HStack(spacing: 5) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 14, height: 14)
                        .background(.orange, in: .circle)
                        .symbolEffect(.pulse, options: .repeating)
                    Text(title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                SocialChatDeliveryBubbles(state: state, progress: progress)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 6)
        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: state == .waiting)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }

    private var title: String {
        switch state {
        case .sending: return "Odesílá se"
        case .waiting: return "Čeká na připojení"
        case .sent: return "Odesláno"
        case .read: return "Přečteno"
        }
    }
}

/// Dvě bublinky vedle sebe; jejich náplň stoupá zdola jako hladina.
private struct SocialChatDeliveryBubbles: View {
    var state: SocialChatDeliveryStatus.State
    var progress: Double?

    @State private var first: CGFloat = 0
    @State private var second: CGFloat = 0
    @State private var pop = false

    var body: some View {
        HStack(spacing: 3) {
            SocialChatFillBubble(level: first, tint: tint)
            SocialChatFillBubble(level: second, tint: tint)
                .scaleEffect(pop ? 1.35 : 1)
        }
        .onAppear {
            if state == .sending {
                // Nová zpráva: první bublinka se začne plnit od nuly.
                first = 0
                withAnimation(.easeOut(duration: 1.4)) { first = targets.0 }
            } else {
                (first, second) = targets
            }
        }
        .onChange(of: state) { old, new in
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { first = targets.0 }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7).delay(new == .read ? 0.12 : 0)) { second = targets.1 }
            if new == .read, old != .read {
                // Přečteno: druhá bublinka krátce poskočí.
                withAnimation(.spring(response: 0.25, dampingFraction: 0.5).delay(0.15)) { pop = true }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6).delay(0.4)) { pop = false }
            }
        }
        .onChange(of: progress) { _, _ in
            guard state == .sending else { return }
            withAnimation(.easeOut(duration: 0.3)) { first = targets.0 }
        }
        .animation(.easeInOut(duration: 0.35), value: state == .read)
    }

    private var targets: (CGFloat, CGFloat) {
        switch state {
        case .sending: return (progress.map { 0.15 + 0.7 * CGFloat($0) } ?? 0.7, 0)
        case .sent, .waiting: return (1, 0)
        case .read: return (1, 1)
        }
    }

    private var tint: Color {
        state == .read ? Theme.brand : .white.opacity(0.6)
    }
}

/// Jedna bublinka: obrys a náplň do výšky `level` (0…1).
private struct SocialChatFillBubble: View {
    var level: CGFloat
    var tint: Color
    static let size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(.clear)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(tint)
                    .frame(height: Self.size * level)
            }
            .clipShape(Circle())
            .overlay(Circle().stroke(tint, lineWidth: 1.1))
            .frame(width: Self.size, height: Self.size)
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

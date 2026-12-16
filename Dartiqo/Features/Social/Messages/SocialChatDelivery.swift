import SwiftUI

/// Stav mé zprávy pod bublinou. Každý stav má jiný tvar:
/// odesílá se = točící se oblouk, čeká = hodiny v oranžovém kolečku, odesláno = obrys kolečka
/// s fajfkou, která se dokreslí, přečteno = profilovka druhého hráče, která vyskočí.
struct SocialChatDeliveryStatus: View {
    enum State: Equatable { case sending, waiting, sent, read }

    var state: State
    var other: SocialAuthor

    var body: some View {
        HStack(spacing: 5) {
            ZStack {
                switch state {
                case .sending:
                    SocialChatSendingArc()
                        .transition(.opacity)
                case .waiting:
                    Image(systemName: "clock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 14, height: 14)
                        .background(.orange, in: .circle)
                        .symbolEffect(.pulse, options: .repeating)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                case .sent:
                    SocialChatSentCheck()
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                case .read:
                    SocialAvatar(author: other, size: 16)
                        .overlay(Circle().stroke(Theme.brand, lineWidth: 1.5))
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                }
            }
            .frame(width: 16, height: 16)
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)
                .contentTransition(.opacity)
        }
        .padding(.horizontal, 6)
        .animation(.spring(response: 0.45, dampingFraction: 0.62), value: state)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }

    private var title: String {
        switch state {
        case .sending: return "Odesílá se…"
        case .waiting: return "Čeká na připojení"
        case .sent: return "Odesláno"
        case .read: return "Přečteno"
        }
    }

    private var tint: Color {
        switch state {
        case .sending, .sent: return .white.opacity(0.45)
        case .waiting: return .orange
        case .read: return Theme.brand.opacity(0.85)
        }
    }
}

/// Odesílá se: krátký oblouk dokola.
private struct SocialChatSendingArc: View {
    @State private var spin = false

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.7)
            .stroke(.white.opacity(0.45), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            .frame(width: 11, height: 11)
            .rotationEffect(.degrees(spin ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 0.8).repeatForever(autoreverses: false)) { spin = true }
            }
    }
}

/// Odesláno: obrys kolečka a fajfka, která se při objevení dokreslí.
private struct SocialChatSentCheck: View {
    @State private var drawn: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.45), lineWidth: 1.3)
            SocialChatCheckShape()
                .trim(from: 0, to: drawn)
                .stroke(.white.opacity(0.7), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .padding(3.5)
        }
        .frame(width: 13, height: 13)
        .onAppear {
            withAnimation(.easeOut(duration: 0.35).delay(0.1)) { drawn = 1 }
        }
    }
}

private struct SocialChatCheckShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY - rect.height * 0.08))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.1))
        return path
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

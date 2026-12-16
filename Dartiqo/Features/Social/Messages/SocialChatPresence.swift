import SwiftUI

// MARK: Druhý hráč v chatu a píše

/// Tři tečky, které postupně poskakují (vlna zleva doprava). Bez animace při „Omezit pohyb“.
struct SocialChatTypingDots: View {
    var color: Color = .white
    var size: CGFloat = 7
    /// Délka jedné vlny v sekundách.
    var period: Double = 1.1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: size * 0.55) {
                ForEach(0..<3, id: \.self) { index in
                    let lift = reduceMotion ? 0 : Self.lift(time: t, index: index, period: period)
                    Circle()
                        .fill(color.opacity(0.4 + 0.6 * lift))
                        .frame(width: size, height: size)
                        .scaleEffect(1 + 0.15 * lift)
                        .offset(y: -lift * size * 0.7)
                }
            }
            .padding(.top, size * 0.7)
        }
        .accessibilityHidden(true)
    }

    /// 0…1: jak vysoko je tečka. Každá je o kousek vlny pozadu, mezi vlnami chvíli všechny stojí.
    static func lift(time: Double, index: Int, period: Double) -> Double {
        let phase = (time / period - Double(index) * 0.16).truncatingRemainder(dividingBy: 1)
        let p = phase < 0 ? phase + 1 : phase
        guard p < 0.5 else { return 0 }
        return sin(p * 2 * .pi)
    }
}

/// Bublina „píše“ na místě další příchozí zprávy, s avatarem jako příchozí zprávy.
struct SocialChatTypingBubble: View {
    var author: SocialAuthor

    var body: some View {
        HStack(alignment: .bottom, spacing: SocialChatSenderAvatar.gap) {
            SocialChatSenderAvatar(author: author, visible: true)
            SocialChatTypingDots(color: .white.opacity(0.9), size: 7)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(Color(white: 0.16), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
        .accessibilityElement()
        .accessibilityLabel("\(author.displayName) píše")
    }
}

/// Profilovka odesílatele vlevo od příchozí zprávy. Jen u poslední zprávy série, jinde prázdné místo,
/// aby bubliny série stály pod sebou.
struct SocialChatSenderAvatar: View {
    static let size: CGFloat = 28
    static let gap: CGFloat = 8
    var author: SocialAuthor
    var visible: Bool

    var body: some View {
        Group {
            if visible {
                SocialAvatar(author: author, size: Self.size)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            } else {
                Color.clear
            }
        }
        .frame(width: Self.size, height: Self.size)
        .accessibilityHidden(true)
    }
}

/// Příchozí zpráva, která přišla do otevřeného chatu: vyskočí zdola zleva (pružina, z rozostření)
/// a krátce se rozsvítí okraj. Po doběhnutí zavolá `done`, ať se při dalším zobrazení nepouští znovu.
struct SocialChatArrival: ViewModifier {
    var active: Bool
    var done: () -> Void
    @State private var shown = false
    @State private var glow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let hidden = active && !shown
        content
            .scaleEffect(hidden && !reduceMotion ? 0.55 : 1, anchor: .bottomLeading)
            .offset(y: hidden && !reduceMotion ? 16 : 0)
            .opacity(hidden ? 0 : 1)
            .blur(radius: hidden && !reduceMotion ? 6 : 0)
            .shadow(color: Theme.brand.opacity(glow ? 0.45 : 0), radius: glow ? 14 : 0)
            .onAppear {
                guard active, !shown else { return }
                withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(response: 0.42, dampingFraction: 0.6)) {
                    shown = true
                }
                guard !reduceMotion else {
                    done()
                    return
                }
                withAnimation(.easeOut(duration: 0.2)) { glow = true }
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    withAnimation(.easeInOut(duration: 0.7)) { glow = false }
                    try? await Task.sleep(for: .milliseconds(750))
                    done()
                }
            }
    }
}

/// Zelená tečka „je tady“ s vlnou, která se rozbíhá do ztracena.
struct SocialChatPresenceDot: View {
    var size: CGFloat = 10
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let p = reduceMotion ? 1 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.6) / 1.6
            ZStack {
                Circle()
                    .fill(Theme.positive)
                    .scaleEffect(1 + 1.4 * p)
                    .opacity(0.55 * (1 - p))
                Circle()
                    .fill(Theme.positive)
                    .overlay(Circle().stroke(.black, lineWidth: 2))
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

/// Avatar v hlavičce: když je druhý hráč v chatu, obkrouží ho zelený kroužek a vpravo dole svítí tečka.
struct SocialChatPresenceAvatar: View {
    var author: SocialAuthor
    var size: CGFloat = 30
    var inChat: Bool

    var body: some View {
        SocialAvatar(author: author, size: size)
            .padding(3)
            .overlay {
                Circle()
                    .strokeBorder(Theme.positive, lineWidth: 2)
                    .scaleEffect(inChat ? 1 : 0.7)
                    .opacity(inChat ? 1 : 0)
            }
            .overlay(alignment: .bottomTrailing) {
                if inChat {
                    SocialChatPresenceDot(size: 10)
                        .offset(x: 1, y: 1)
                        .transition(.scale(scale: 0.1).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.6), value: inChat)
    }
}

/// Krátké oznámení nahoře v chatu, že druhý hráč právě přišel.
struct SocialChatArrivalBanner: View {
    var author: SocialAuthor

    var body: some View {
        HStack(spacing: 8) {
            SocialAvatar(author: author, size: 22)
            Text("\(author.displayName) je v chatu")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            SocialChatPresenceDot(size: 8)
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Píše a je v chatu") {
    VStack(spacing: 24) {
        SocialChatTypingBubble(author: SocialAuthor(publicId: "p-x", username: "matej", first: "Matěj", last: "Novák", photo: nil))
        HStack(spacing: 6) {
            Text("píše").font(.caption2.weight(.semibold)).foregroundStyle(Theme.positive)
            SocialChatTypingDots(color: Theme.positive, size: 3.5)
        }
        SocialChatPresenceDot()
    }
    .padding()
    .background(.black)
}

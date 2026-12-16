import AVFoundation
import SwiftUI

// MARK: - Nastavení

/// Přepínače efektů zpráv (Nastavení → Zprávy). Výchozí: zapnuto.
enum SocialChatEffectSettings {
    static let animationsKey = "social.chat.effects.animations"
    static let soundKey = "social.chat.effects.sound"
}

/// Rozehraný duel pro `fullScreenCover`.
struct SocialChatDuelTarget: Identifiable, Equatable {
    let id: String
}

// MARK: - Dart Streak v hlavičce

/// Nenápadný odznak „🔥 12“ vedle jména. Série, která dnes ještě nepokračovala, je ztlumená.
struct SocialStreakBadge: View {
    let streak: SocialStreak

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(streak.atRisk ? .white.opacity(0.45) : Theme.brand)
            Text("\(streak.current)")
                .font(.caption2.weight(.heavy).monospacedDigit())
                .foregroundStyle(streak.atRisk ? .white.opacity(0.55) : .white)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 1)
        .background((streak.atRisk ? Color.white : Theme.brand).opacity(0.14), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Společná série \(streak.current) " + SocialStreakText.days(streak.current)
                            + (streak.atRisk ? ", dnes ještě nepokračovala" : ""))
    }
}

enum SocialStreakText {
    static func days(_ n: Int) -> String {
        n == 1 ? "den" : (2...4).contains(n) ? "dny" : "dní"
    }
}

// MARK: - Reakce pod bublinou

/// Reakce pod bublinou: emoji a šipkařské odznaky s počtem. Klepnutí přepne moji reakci.
struct SocialReactionChips: View {
    let reactions: [SocialMessageReaction]
    let mine: Bool
    var onToggle: (String) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(reactions, id: \.key) { reaction in
                Button { onToggle(reaction.key) } label: {
                    HStack(spacing: 3) {
                        if let icon = reaction.icon {
                            Image(systemName: icon)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Theme.brand)
                            Text(reaction.title)
                                .font(.caption2.weight(.heavy))
                        } else {
                            Text(reaction.key).font(.caption)
                        }
                        if reaction.count > 1 {
                            Text("\(reaction.count)")
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(reaction.mine ? Theme.brand.opacity(0.25) : Color(white: 0.18), in: Capsule())
                    .overlay(Capsule().strokeBorder(reaction.mine ? Theme.brand.opacity(0.7) : .white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(reaction.title), \(reaction.count)" + (reaction.mine ? ", tvoje reakce" : ""))
                .accessibilityHint(reaction.mine ? "Odebere tvoji reakci." : "Přidá stejnou reakci.")
                .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: reactions)
    }
}

// MARK: - Efekty zpráv

/// Přehrávač efektů: každá zpráva jen jednou a jen čerstvá (stará historie se po přeinstalaci znovu nespustí).
@MainActor
@Observable
final class SocialChatEffectPlayer {
    struct Playing: Identifiable, Equatable {
        let id: String
        let effect: SocialMessageEffect
    }

    private(set) var playing: Playing?
    private var queue: [Playing] = []
    private static let playedKey = "social.chat.effects.played"
    private static let freshness: TimeInterval = 15 * 60
    private let speech = AVSpeechSynthesizer()

    /// Zpráva se ukázala: přehrát efekt, pokud ho ještě nepřehrála a je čerstvá.
    func trigger(_ message: SocialMessage) {
        guard let effect = message.effect, !message.deleted, !message.hiddenForMe else { return }
        guard UserDefaults.standard.object(forKey: SocialChatEffectSettings.animationsKey) as? Bool ?? true else { return }
        // clientId se po potvrzení serverem nemění: lokální i serverová podoba je jedna zpráva.
        let key = message.clientId
        var played = UserDefaults.standard.stringArray(forKey: Self.playedKey) ?? []
        guard !played.contains(key), playing?.id != key, !queue.contains(where: { $0.id == key }) else { return }
        if let date = SocialBattleFormat.date(message.createdAt), Date.now.timeIntervalSince(date) > Self.freshness { return }
        played.append(key)
        UserDefaults.standard.set(Array(played.suffix(300)), forKey: Self.playedKey)
        let item = Playing(id: key, effect: effect)
        if playing == nil { start(item) } else { queue.append(item) }
    }

    func finished() {
        playing = nil
        if !queue.isEmpty { start(queue.removeFirst()) }
    }

    private func start(_ item: Playing) {
        playing = item
        guard UserDefaults.standard.object(forKey: SocialChatEffectSettings.soundKey) as? Bool ?? true else { return }
        let phrase: String? = switch item.effect.key {
        case .oneEighty: "One hundred and eighty!"
        case .gameShot: "Game shot!"
        case .nineDarter: "Nine darter!"
        case .bullseye, .personalRecord: nil
        }
        guard let phrase else { return }
        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utterance.rate = 0.45
        utterance.pitchMultiplier = 0.85
        speech.stopSpeaking(at: .immediate)
        speech.speak(utterance)
    }
}

/// Vrstva efektu nad chatem: neblokuje dotyky a po doběhnutí zmizí sama. Reduce Motion = jen krátký nápis.
struct SocialChatEffectOverlay: View {
    let player: SocialChatEffectPlayer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let item = player.playing {
                SocialChatEffectView(effect: item.effect, reduceMotion: reduceMotion)
                    .id(item.id)
                    .task(id: item.id) {
                        try? await Task.sleep(for: .seconds(SocialChatEffectView.duration(item.effect, reduceMotion: reduceMotion)))
                        player.finished()
                    }
                    .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        .animation(.easeOut(duration: 0.25), value: player.playing)
        .accessibilityHidden(true)
    }
}

/// Jeden efekt. Ověřený (skutečný výsledek) je zlatý a s odznakem „Ověřeno“, zvolený odesílatelem v barvě aplikace.
struct SocialChatEffectView: View {
    let effect: SocialMessageEffect
    let reduceMotion: Bool
    @State private var start = Date.now

    static func duration(_ effect: SocialMessageEffect, reduceMotion: Bool) -> Double {
        if reduceMotion { return 1.6 }
        return effect.key == .nineDarter ? 3.4 : 2.4
    }

    private var tint: Color { effect.verified || effect.key == .nineDarter || effect.key == .personalRecord ? Theme.gold : Theme.brand }

    var body: some View {
        if reduceMotion {
            banner(progress: 0.5)
        } else {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSince(start)
                let total = Self.duration(effect, reduceMotion: false)
                ZStack {
                    if effect.key == .nineDarter {
                        Color.black.opacity(0.55 * fade(t, total)).ignoresSafeArea()
                    }
                    particles(t)
                    scene(t)
                    banner(progress: t / total)
                        .opacity(fade(t, total))
                }
            }
        }
    }

    /// Náběh a doznění (0…1).
    private func fade(_ t: Double, _ total: Double) -> Double {
        min(1, t / 0.2) * min(1, max(0, (total - t) / 0.4))
    }

    private var title: String {
        switch effect.key {
        case .oneEighty: "ONE HUNDRED AND EIGHTY"
        case .bullseye: "BULLSEYE"
        case .gameShot: "GAME SHOT"
        case .nineDarter: "9 DARTER"
        case .personalRecord: "OSOBNÍ REKORD"
        }
    }

    private func banner(progress: Double) -> some View {
        VStack(spacing: 6) {
            if effect.key == .oneEighty {
                Text("180")
                    .font(.system(size: 88, weight: .black, design: .rounded))
                    .foregroundStyle(tint)
                    .shadow(color: tint.opacity(0.6), radius: 18)
            }
            Text(title)
                .font(.system(size: effect.key == .nineDarter ? 46 : 22, weight: .black, design: .rounded))
                .tracking(effect.key == .nineDarter ? 2 : 1.5)
                .foregroundStyle(effect.key == .oneEighty ? .white : tint)
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.6), radius: 8)
            if effect.verified {
                Label("Ověřeno", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.gold, in: Capsule())
            }
        }
        .scaleEffect(reduceMotion ? 1 : 0.85 + 0.15 * min(1, progress * 6))
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private func scene(_ t: Double) -> some View {
        switch effect.key {
        case .oneEighty:
            // Tři šipky přiletí postupně do T20.
            GeometryReader { geo in
                ForEach(0..<3, id: \.self) { i in
                    let delay = Double(i) * 0.18
                    let p = min(1, max(0, (t - delay) / 0.35))
                    let eased = 1 - pow(1 - p, 3)
                    let target = CGPoint(x: geo.size.width / 2 + CGFloat(i - 1) * 26, y: geo.size.height / 2 - 120)
                    let from = CGPoint(x: geo.size.width + 60, y: geo.size.height * 0.75)
                    Image(systemName: "arrow.up.left")
                        .font(.system(size: 34, weight: .heavy))
                        .foregroundStyle(tint)
                        .rotationEffect(.degrees(-8))
                        .position(x: from.x + (target.x - from.x) * eased, y: from.y + (target.y - from.y) * eased)
                        .opacity(p > 0 ? 1 : 0)
                }
            }
        case .bullseye, .gameShot:
            board(t)
        case .nineDarter, .personalRecord:
            Image(systemName: effect.key == .nineDarter ? "crown.fill" : "medal.fill")
                .font(.system(size: 70, weight: .bold))
                .foregroundStyle(Theme.gold)
                .shadow(color: Theme.gold.opacity(0.7), radius: 24)
                .scaleEffect(0.6 + 0.4 * min(1, t / 0.4))
                .offset(y: -140)
        }
    }

    /// Terč: u Bullseye zásah do středu, u Game Shot rozsvícený double.
    private func board(_ t: Double) -> some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width, size.height) / 2
            let rings: [(Double, Color)] = [(1, Color(white: 0.12)), (0.62, Color(white: 0.2)), (0.16, .green.opacity(0.8)), (0.07, .red)]
            for (scale, color) in rings {
                let rr = r * scale
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)), with: .color(color))
            }
            if effect.key == .gameShot {
                // Rozsvícený double (vnější prstenec) – vítězný double.
                var ring = Path()
                ring.addArc(center: c, radius: r * 0.95, startAngle: .degrees(-99), endAngle: .degrees(-81), clockwise: false)
                ctx.stroke(ring, with: .color(tint.opacity(min(1, t / 0.3))), lineWidth: r * 0.1)
            } else {
                let p = min(1, t / 0.35)
                let pulse = r * 0.07 * (1 + 2 * p)
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - pulse, y: c.y - pulse, width: pulse * 2, height: pulse * 2)),
                           with: .color(tint.opacity(1 - p)), lineWidth: 3)
            }
        }
        .frame(width: 150, height: 150)
        .scaleEffect(0.7 + 0.3 * min(1, t / 0.3))
        .offset(y: -150)
    }

    /// Částice: jemné u Bullseye, oslava u Game Shot, zlatý déšť u 9 Darter a rekordu.
    private func particles(_ t: Double) -> some View {
        let count: Int = switch effect.key {
        case .nineDarter: 90
        case .gameShot, .personalRecord: 50
        case .bullseye: 24
        case .oneEighty: effect.verified ? 40 : 20
        }
        return Canvas { ctx, size in
            for i in 0..<count {
                let seed = Double(i) * 12.9898
                let rx = (sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                let ry = (sin(seed * 1.7) * 23421.631).truncatingRemainder(dividingBy: 1)
                let speed = 140 + abs(ry) * 260
                let x = size.width * (0.5 + rx * 0.9)
                let y = -20 + (t * speed + abs(ry) * size.height * 0.3)
                guard y < size.height + 20 else { continue }
                let rect = CGRect(x: x, y: y, width: 6, height: 10)
                let color = i % 3 == 0 ? tint : (i % 3 == 1 ? Color.white : tint.opacity(0.6))
                ctx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
            }
        }
        .ignoresSafeArea()
    }
}

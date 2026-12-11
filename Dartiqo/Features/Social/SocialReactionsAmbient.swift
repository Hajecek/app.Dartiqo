import SwiftUI

/// Barva, kterou hraje reakce: pozadí obrazovky i rub karty.
enum SocialReactionTint {
    static func color(for emoji: String?) -> Color {
        switch emoji ?? "❤️" {
        case "❤️", "😍", "🥰": Color(red: 0.95, green: 0.22, blue: 0.32)
        case "🎯": Color(red: 0.93, green: 0.3, blue: 0.2)
        case "🔥": Color(red: 1.0, green: 0.5, blue: 0.1)
        case "😂", "🤣", "👏", "🏆", "⭐️": Color(red: 1.0, green: 0.8, blue: 0.1)
        case "😮", "😱", "🤯": Color(red: 0.35, green: 0.55, blue: 1.0)
        case "😢", "😭": Color(red: 0.3, green: 0.6, blue: 0.95)
        case "💪", "🍀": Color(red: 0.25, green: 0.8, blue: 0.45)
        default: Theme.brand
        }
    }
}

/// Jeden výbuch emoji při odhození karty.
struct SocialReactionBurst: Identifiable, Equatable {
    let id = UUID()
    let start: Date
    let emoji: String
    /// 1 doprava, -1 doleva.
    let direction: CGFloat

    static let duration: TimeInterval = 1.4
}

/// Živé pozadí přehledu reakcí: vlnící se gradient v barvě horní reakce,
/// poletující emoji ze všech reakcí a výbuchy při odhození karet.
struct SocialReactionsAmbient: View {
    var tint: Color
    var emojis: [String]
    var bursts: [SocialReactionBurst]
    var still: Bool

    /// Plynulý přechod barvy: odkud, kam a kdy změna začala.
    @State private var from: Color = Theme.brand
    @State private var to: Color = Theme.brand
    @State private var changed = Date.distantPast

    var body: some View {
        Group {
            if still {
                mesh(time: 0, color: tint)
            } else {
                TimelineView(.animation) { context in
                    let time = context.date.timeIntervalSinceReferenceDate
                    let progress = min(max(context.date.timeIntervalSince(changed) / 0.9, 0), 1)
                    let eased = progress * progress * (3 - 2 * progress)
                    ZStack {
                        mesh(time: time, color: from.mix(with: to, by: eased))
                        particles(date: context.date)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear { from = tint; to = tint }
        .onChange(of: tint) { _, new in
            from = to
            to = new
            changed = .now
        }
    }

    // MARK: Gradient

    private func mesh(time: TimeInterval, color: Color) -> some View {
        let s = Float(sin(time * 0.35)), c = Float(cos(time * 0.28))
        let s2 = Float(sin(time * 0.22 + 1.3))
        return MeshGradient(
            width: 3, height: 3,
            points: [
                [0, 0], [0.5 + 0.12 * s, 0], [1, 0],
                [0, 0.45 + 0.1 * c], [0.5 + 0.16 * s2, 0.5 + 0.14 * s], [1, 0.55 - 0.1 * s2],
                [0, 1], [0.5 - 0.12 * c, 1], [1, 1],
            ],
            colors: [
                .black, color.opacity(0.32), .black,
                color.opacity(0.18), color.opacity(0.42), Theme.brand.opacity(0.14),
                .black, color.opacity(0.22), .black,
            ]
        )
        .background(.black)
    }

    // MARK: Emoji

    private func particles(date: Date) -> some View {
        Canvas { context, size in
            let symbols = (emojis.isEmpty ? ["❤️"] : emojis).map { context.resolve(Text($0).font(.system(size: 30))) }
            let time = date.timeIntervalSinceReferenceDate

            // Pomalu stoupající emoji v pozadí. Pozice jen z času, žádný stav.
            for index in 0..<16 {
                let seed = Double(index) * 12.9898
                let rand = { (k: Double) in (sin(seed * k) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude }
                let speed = 0.025 + rand(1.7) * 0.035
                let phase = (time * speed + rand(2.3)).truncatingRemainder(dividingBy: 1)
                let y = size.height * (1.08 - phase * 1.16)
                let x = size.width * rand(3.1) + sin(time * (0.4 + rand(4.7) * 0.5) + seed) * 22
                let scale = 0.45 + rand(5.3) * 0.6
                // Na začátku a na konci cesty zmizí, ať se neobjevují skokem.
                let fade = min(phase / 0.15, (1 - phase) / 0.15, 1)
                var layer = context
                layer.opacity = 0.16 * fade * (0.6 + scale * 0.5)
                layer.translateBy(x: x, y: y)
                layer.rotate(by: .degrees(sin(time * 0.6 + seed) * 14))
                layer.scaleBy(x: scale, y: scale)
                layer.draw(symbols[index % symbols.count], at: .zero)
            }

            // Výbuchy z místa, kam odletěla karta.
            for burst in bursts {
                let age = date.timeIntervalSince(burst.start)
                guard age >= 0, age < SocialReactionBurst.duration else { continue }
                let symbol = context.resolve(Text(burst.emoji).font(.system(size: 34)))
                let origin = CGPoint(x: size.width / 2 + burst.direction * size.width * 0.18, y: size.height * 0.46)
                for index in 0..<16 {
                    let seed = Double(index) * 7.31 + Double(burst.start.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100))
                    let rand = { (k: Double) in (sin(seed * k) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude }
                    // Vějíř ve směru hodu, část i nahoru a dozadu.
                    let angle = (burst.direction > 0 ? 0 : Double.pi) + (rand(1.3) - 0.5) * 2.4 - (burst.direction > 0 ? 0.5 : -0.5)
                    let speed = 260 + rand(2.9) * 420
                    let x = origin.x + cos(angle) * speed * age
                    let y = origin.y - sin(angle) * speed * age * 0.8 + 520 * age * age - 120 * age
                    let life = 1 - age / SocialReactionBurst.duration
                    var layer = context
                    layer.opacity = life
                    layer.translateBy(x: x, y: y)
                    layer.rotate(by: .degrees((rand(4.1) - 0.5) * 540 * age))
                    let scale = (0.55 + rand(6.7) * 0.75) * (0.6 + 0.4 * life)
                    layer.scaleBy(x: scale, y: scale)
                    layer.draw(symbol, at: .zero)
                }
            }
        }
    }
}

/// Otočení karty kolem svislé osy: do poloviny je vidět líc, pak rub.
struct SocialCardFlip<Back: View>: ViewModifier, Animatable {
    var angle: Double
    var back: Back

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let showsBack = angle.truncatingRemainder(dividingBy: 360).magnitude > 90
        content
            .opacity(showsBack ? 0 : 1)
            .overlay {
                back
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(showsBack ? 1 : 0)
            }
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
    }
}

/// Rub karty: velké emoji v barvě reakce, kdo a kdy.
struct SocialReactionCardBack: View {
    var entry: SocialReactionEntry

    var body: some View {
        let tint = SocialReactionTint.color(for: entry.emoji)
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [tint.opacity(0.55), Color(white: 0.08)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .background(Color(white: 0.08), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            // Jemný vzor terče, ať rub nepůsobí prázdně.
            ForEach(1..<5) { ring in
                Circle()
                    .strokeBorder(.white.opacity(0.06), lineWidth: 1.5)
                    .frame(width: CGFloat(ring) * 70, height: CGFloat(ring) * 70)
            }
            VStack(spacing: 14) {
                Text(entry.emoji ?? "❤️")
                    .font(.system(size: 96))
                    .shadow(color: tint.opacity(0.7), radius: 24)
                VStack(spacing: 4) {
                    SocialAvatar(author: entry.author, size: 44)
                        .padding(.bottom, 4)
                    Text(entry.mine ? "Ty" : entry.author.displayName)
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("@\(entry.author.username)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text("\(entry.hasPhoto ? "Selfie reakce" : "Reakce") · \(SocialDate.relative(SocialDate.parse(entry.at), now: context.date))")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.1), in: Capsule())
                            .padding(.top, 8)
                    }
                }
            }
            .padding(20)
            VStack {
                Spacer()
                Label("Klepni a otoč zpátky", systemImage: "hand.tap")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.bottom, 16)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(tint.opacity(0.7), lineWidth: 1.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

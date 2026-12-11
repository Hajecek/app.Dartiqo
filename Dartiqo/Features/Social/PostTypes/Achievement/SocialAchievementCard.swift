import SwiftUI

/// Vzhled úspěchu podle zdroje: štítek, ikona a barvy přechodu. Texty typu jsou jen tady.
extension SocialAchievement {
    /// Štítek zdroje nad názvem.
    var sourceLabel: String {
        switch source {
        case .training: "Trénink"
        case .career: "Kariéra"
        case .record: "Osobní rekord"
        }
    }

    /// Velká ikona: trénink podle katalogu, kariéra trofej, rekord podle `PlayerRecord`.
    var symbol: String {
        switch source {
        case .training: TrainingAchievements.symbol(key)
        case .career: "trophy.fill"
        case .record: PlayerRecord.icon(for: key) ?? "star.fill"
        }
    }

    /// Barvy přechodu: trénink zelená, kariéra žlutá do zlaté, rekord modrá.
    var tints: [Color] {
        switch source {
        case .training: [Theme.positive, Theme.positive]
        case .career: [Theme.brand, Theme.gold]
        case .record: [Theme.sky, Theme.sky]
        }
    }

    /// Datum česky („3. prosince 2026“), nebo nil, když chybí či nejde přečíst.
    var formattedDate: String? {
        guard let date, let parsed = Self.parser.date(from: date) else { return nil }
        return Self.printer.string(from: parsed)
    }

    /// „Úspěch: {title}, {value}“.
    var accessibilitySummary: String {
        ["Úspěch: " + title, value].compactMap { $0 }.joined(separator: ", ")
    }

    private static let parser: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter
    }()

    private static let printer: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "d. MMMM y"
        return formatter
    }()
}

/// Sdílený úspěch ve feedu: tmavá karta s přechodem v barvě zdroje, velkou ikonou,
/// názvem, hodnotou a popisem. Přes kartu přejede lesk a kolem ikony jiskří pár částic;
/// s omezeným pohybem je karta statická.
struct SocialAchievementCard: View {
    let achievement: SocialAchievement

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Světelný pruh, který přejede přes kartu.
    @State private var sweep = false
    /// Částice pomalu blikají.
    @State private var twinkle = false

    private static let radius: CGFloat = 18

    /// Rozmístění částic kolem ikony: posun, velikost a zpoždění blikání.
    private static let particles: [(x: CGFloat, y: CGFloat, size: CGFloat, delay: Double)] = [
        (-34, -30, 7, 0), (36, -26, 5, 0.6), (40, 24, 6, 1.1), (-38, 28, 4, 0.3), (0, -44, 4, 0.9)
    ]

    private var accent: Color { achievement.tints[0] }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            emblem
            VStack(alignment: .leading, spacing: 4) {
                header
                Text(achievement.title)
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if let value = achievement.value {
                    Text(value)
                        .font(.system(size: 30, weight: .black).width(.expanded).monospacedDigit())
                        .foregroundStyle(LinearGradient(colors: achievement.tints, startPoint: .leading, endPoint: .trailing))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .shadow(color: accent.opacity(0.35), radius: 10)
                }
                if let detail = achievement.detail {
                    Text(detail)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                if let date = achievement.formattedDate {
                    Text(date)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background { backdrop }
        .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .strokeBorder(LinearGradient(colors: [accent.opacity(0.45), .white.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .onAppear(perform: animateIn)
        // Nekonečné blikání mimo obrazovku zastavíme.
        .onDisappear { twinkle = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(achievement.accessibilitySummary)
    }

    private func animateIn() {
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 1.3).delay(0.35)) { sweep = true }
        // Blikání má vlastní .animation přímo u částic, aby nerozhýbalo rozložení.
        twinkle = true
    }

    /// Blikání běží jen při zapnutém `twinkle`; vypnutí po zmizení karty je okamžité.
    private func twinkleAnimation(delay: Double) -> Animation? {
        reduceMotion || !twinkle ? nil : .easeInOut(duration: 1.6).repeatForever(autoreverses: true).delay(delay)
    }

    // MARK: Části

    private var header: some View {
        Text(achievement.sourceLabel)
            .font(.system(size: 11, weight: .heavy))
            .kerning(0.6)
            .textCase(.uppercase)
            .foregroundStyle(accent)
            .lineLimit(1)
    }

    /// Ikona v zářícím kruhu a kolem ní částice.
    private var emblem: some View {
        ZStack {
            Circle()
                .fill(accent.opacity(0.28))
                .frame(width: 96, height: 96)
                .blur(radius: 22)
            Circle()
                .fill(LinearGradient(colors: achievement.tints.map { $0.opacity(0.22) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().strokeBorder(LinearGradient(colors: [accent.opacity(0.7), accent.opacity(0.1)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                .frame(width: 68, height: 68)
            Image(systemName: achievement.symbol)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(LinearGradient(colors: achievement.tints, startPoint: .top, endPoint: .bottom))
                .shadow(color: accent.opacity(0.5), radius: 8)
            ForEach(Self.particles.indices, id: \.self) { index in
                let particle = Self.particles[index]
                Image(systemName: "sparkle")
                    .font(.system(size: particle.size, weight: .black))
                    .foregroundStyle(accent)
                    .opacity(reduceMotion ? 0.6 : (twinkle ? 0.9 : 0.15))
                    .scaleEffect(reduceMotion ? 1 : (twinkle ? 1.2 : 0.7))
                    .offset(x: particle.x, y: particle.y)
                    .animation(twinkleAnimation(delay: particle.delay), value: twinkle)
            }
        }
        .frame(width: 84, height: 96)
    }

    /// Tmavý podklad s přechodem v barvě zdroje a světelným pruhem.
    private var backdrop: some View {
        ZStack {
            LinearGradient(colors: [accent.opacity(0.26), Theme.cardInk], startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: [.clear, achievement.tints[1].opacity(0.14)], startPoint: .top, endPoint: .bottomTrailing)
            GeometryReader { geo in
                LinearGradient(colors: [.clear, .white.opacity(0.12), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 90)
                    .rotationEffect(.degrees(18))
                    .offset(x: sweep ? geo.size.width + 60 : -150)
                    .frame(height: geo.size.height * 1.6)
                    .offset(y: -geo.size.height * 0.3)
            }
            .allowsHitTesting(false)
        }
    }
}

/// Dlaždice úspěchu v mřížce profilu: přechod v barvě zdroje, ikona a název.
struct SocialAchievementTile: View {
    let achievement: SocialAchievement

    private var accent: Color { achievement.tints[0] }

    var body: some View {
        ZStack {
            RadialGradient(colors: [accent.opacity(0.38), Theme.cardInk], center: .center, startRadius: 4, endRadius: 130)
            VStack(spacing: 6) {
                Image(systemName: achievement.symbol)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: achievement.tints, startPoint: .top, endPoint: .bottom))
                    .shadow(color: accent.opacity(0.5), radius: 10)
                Text(achievement.title)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                if let value = achievement.value {
                    Text(value)
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(accent)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

#Preview("Úspěchy") {
    let training = TrainingAchievements.keys[3]
    ScrollView {
        VStack(spacing: 16) {
            SocialAchievementCard(achievement: SocialAchievement(
                source: .training, key: training, title: TrainingAchievements.title(training),
                detail: nil, value: nil, date: "2026-12-03", careerId: nil))
            SocialAchievementCard(achievement: SocialAchievement(
                source: .career, key: "first_title", title: "První titul v kariéře",
                detail: nil, value: nil, date: "2026-11-20", careerId: nil))
            SocialAchievementCard(achievement: SocialAchievement(
                source: .record, key: "highest-checkout", title: PlayerRecord.title(for: "highest-checkout") ?? "",
                detail: nil, value: "121", date: "2026-12-10", careerId: nil))
            // Starší rekord bez data.
            SocialAchievementCard(achievement: SocialAchievement(
                source: .record, key: "match-average", title: PlayerRecord.title(for: "match-average") ?? "",
                detail: nil, value: "78,4", date: nil, careerId: nil))
            HStack(spacing: 8) {
                SocialAchievementTile(achievement: SocialAchievement(
                    source: .record, key: "best-visit", title: PlayerRecord.title(for: "best-visit") ?? "",
                    detail: nil, value: "140", date: nil, careerId: nil))
                    .aspectRatio(3 / 4, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .padding()
    }
    .background(.black)
}

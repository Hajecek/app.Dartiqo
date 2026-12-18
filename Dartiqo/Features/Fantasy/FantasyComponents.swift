import SwiftUI

/// Vizuální jazyk Fantasy: černé plochy, žlutý akcent Dartiqo, výrazná široká typografie.
enum FantasyStyle {
    /// Tlačítka v horní liště jako v systému: na tmavé bílá. Nad plochou v barvě klubu platí `FantasyStore.barTint`.
    static let bar = Color.white
    static let surface = Color.white.opacity(0.075)
    static let raised = Color.white.opacity(0.13)
    static let line = Color.white.opacity(0.08)
    static let dim = Color.white.opacity(0.45)

    static func categoryColor(_ code: String) -> Color {
        switch code {
        case "SUPERSTAR": Theme.brand
        case "ELITE": Color(red: 1, green: 0.55, blue: 0.2)
        case "CHALLENGER": Color(red: 0.36, green: 0.66, blue: 1)
        case "CONTENDER": Color(red: 0.3, green: 0.85, blue: 0.55)
        case "UNDERDOG": Color(red: 0.78, green: 0.5, blue: 1)
        // Pozice Tactical Five
        case "CAPTAIN": Color(red: 0.96, green: 0.76, blue: 0.27)
        case "POWER": Color(red: 1, green: 0.36, blue: 0.36)
        case "FINISHER": Color(red: 0.31, green: 0.6, blue: 1)
        case "SNIPER": Color(red: 0.72, green: 0.44, blue: 1)
        case "WARRIOR": Color(red: 0.2, green: 0.81, blue: 0.44)
        default: .white
        }
    }

    static func color(hex: String) -> Color {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return Theme.brand }
        return Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.expanded) }

    /// Barva písma na plné barevné ploše: černá na světlé barvě, bílá na tmavé.
    static func ink(on color: Color) -> Color {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.299 * r + 0.587 * g + 0.114 * b > 0.55 ? .black : .white
    }
}

/// Klubový emblém: symbol na barevném štítu. Má-li klub vlastní logo (`logo` = adresa ze serveru),
/// ukáže obrázek; emblém je vidět, než se načte, a když logo není.
struct FantasyEmblemBadge: View {
    var code: String
    var primary: Color = Theme.brand
    var secondary: Color = .black
    var size: CGFloat = 44
    var logo: String? = nil

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(primary.gradient)
            Image(systemName: FantasyText.emblemSymbol(code))
                .font(.system(size: size * 0.46, weight: .black))
                .foregroundStyle(secondary)
            if let shown = logo == nil ? nil : (image ?? cached) {
                Image(uiImage: shown)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .transition(.opacity)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
        .task(id: logo) {
            guard let logo else { image = nil; return }
            #if DEBUG
            if let demo = FantasyDemoLogo.image(logo) { image = demo; return }
            #endif
            if let data = await SocialMediaCache.shared.messageImage(path: logo), let ui = UIImage(data: data) {
                withAnimation(.easeOut(duration: 0.2)) { image = ui }
            }
        }
        .overlay(
            // Tenký okraj: emblém zůstane vidět i na stejně barevném podkladu (zvýrazněný řádek)
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).strokeBorder(Color.black.opacity(0.35), lineWidth: max(1, size / 36))
        )
        .accessibilityHidden(true)
    }

    /// Logo už v mezipaměti: ukáže se hned, bez probliknutí emblému.
    private var cached: UIImage? {
        guard let logo, let data = SocialMediaCache.shared.cachedMessageImage(path: logo) else { return nil }
        return UIImage(data: data)
    }
}

/// Štítek kategorie s násobičem bodů.
struct FantasyCategoryTag: View {
    var code: String
    var showMultiplier = false

    var body: some View {
        let cat = FantasyCategory(rawValue: code)
        HStack(spacing: 4) {
            Text(FantasySlot.name(code))
            if showMultiplier, let cat { Text(cat.multiplier.replacingOccurrences(of: ".", with: ",")).opacity(0.65) }
        }
        .font(.system(size: 11, weight: .bold))
        .lineLimit(1)
        .fixedSize()
        .foregroundStyle(.black)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(FantasyStyle.categoryColor(code), in: Capsule())
    }
}

/// Malý kulatý odznak (C = kapitán, V = vicekapitán).
struct FantasyArmband: View {
    var letter: String
    var filled = true

    var body: some View {
        Text(letter)
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(filled ? .black : .white)
            .frame(width: 20, height: 20)
            .background(filled ? Theme.brand : Color.white.opacity(0.18), in: Circle())
            .accessibilityLabel(letter == "C" ? "Kapitán" : "Vicekapitán")
    }
}

/// Profilovka hráče v kroužku; bez fotky iniciály.
struct FantasyPlayerAvatar: View {
    var name: String
    var category: String
    var size: CGFloat = 48
    var photo: FantasyPhoto?

    var body: some View {
        let initials = name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
        FantasyPhotoFill(photo: photo) {
            Text(initials)
                .font(.system(size: size * 0.36, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
        }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .background(
                Circle().fill(LinearGradient(colors: [FantasyStyle.categoryColor(category).opacity(0.55), Color(white: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(Circle().strokeBorder(FantasyStyle.categoryColor(category).opacity(0.8), lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

/// Výrazné číslo s popiskem (body, hotovost, pořadí).
struct FantasyStat: View {
    var label: String
    var value: String
    var tint: Color = .white
    var large = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .kerning(1)
                .foregroundStyle(FantasyStyle.dim)
            Text(value)
                .font(FantasyStyle.display(large ? 30 : 20))
                .kerning(-0.6)
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct FantasySectionTitle: View {
    var title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(.white)
            Spacer()
            if let trailing {
                Text(trailing).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 10)
        .accessibilityAddTraits(.isHeader)
    }
}

struct FantasyCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
    }
}

/// Výběr ze sekcí jako skleněné čipy; vybraný v barvě klubu.
struct FantasyChipPicker<Value: Hashable>: View {
    var options: [Value]
    @Binding var selection: Value
    var tint: Color
    var label: (Value) -> String
    var symbol: ((Value) -> String)? = nil

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { o in
                        let on = selection == o
                        Button { withAnimation(.snappy) { selection = o } } label: {
                            HStack(spacing: 6) {
                                if let symbol { Image(systemName: symbol(o)).font(.caption.weight(.bold)) }
                                Text(label(o)).font(.subheadline.weight(on ? .heavy : .semibold))
                            }
                            .foregroundStyle(on ? .black : .white.opacity(0.78))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .glassEffect(on ? .regular.tint(tint).interactive() : .regular.interactive(), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .scrollIndicators(.hidden)
    }
}

/// Pořadí v kruhu; první tři mají medaili.
struct FantasyRankBadge: View {
    var rank: Int
    var size: CGFloat = 30

    var body: some View {
        let medal: Color? = switch rank {
        case 1: Color(red: 1.0, green: 0.80, blue: 0.25)
        case 2: Color(white: 0.78)
        case 3: Color(red: 0.85, green: 0.55, blue: 0.32)
        default: nil
        }
        Text("\(rank)")
            .font(.system(size: rank > 99 ? 10 : 13, weight: .heavy).width(.expanded))
            .foregroundStyle(medal == nil ? Color.secondary : Color.black)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: size, height: size)
            .background {
                if let medal {
                    Circle().fill(LinearGradient(colors: [medal, medal.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                } else {
                    Circle().fill(Color.white.opacity(0.06))
                }
            }
    }
}

/// Šipka posunu v pořadí.
struct FantasyMovement: View {
    var value: Int?

    var body: some View {
        if let m = value, m != 0 {
            HStack(spacing: 2) {
                Image(systemName: m > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill").font(.system(size: 8))
                Text("\(abs(m))")
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(m > 0 ? Theme.positive : .red)
            .accessibilityLabel(m > 0 ? "posun o \(m) nahoru" : "posun o \(-m) dolů")
        }
    }
}

/// Prázdný / chybový stav.
struct FantasyPlaceholder: View {
    var symbol: String
    var title: String
    var text: String?
    var tint: Color = .white

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(tint.opacity(0.8))
            Text(title)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if let text {
                Text(text)
                    .font(.system(size: 14))
                    .foregroundStyle(FantasyStyle.dim)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 28)
    }
}

/// Kostra při načítání.
struct FantasySkeleton: View {
    var height: CGFloat = 120
    @State private var on = false

    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(FantasyStyle.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(on ? 0.05 : 0.0))
            )
            .frame(height: height)
            .padding(.horizontal, 20)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever()) { on = true } }
            .accessibilityHidden(true)
    }
}

/// Místo, kde se teprve načítá text: drží přesně jeho rozměr, po načtení se do něj obsah prolne.
private struct FantasyPending: ViewModifier {
    var on: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(on ? 0 : 1)
            .overlay {
                if on {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.14))
                        .padding(.vertical, 2)
                        .phaseAnimator(reduceMotion ? [1.0] : [1.0, 0.4]) { v, o in v.opacity(o) } animation: { _ in .easeInOut(duration: 0.8) }
                        .transition(.opacity)
                }
            }
            .accessibilityHidden(on)
    }
}

extension View {
    func fantasyPending(_ on: Bool) -> some View { modifier(FantasyPending(on: on)) }
}

/// Hlavní žluté tlačítko.
struct FantasyPrimaryButtonStyle: ButtonStyle {
    var enabled = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy).width(.expanded))
            .foregroundStyle(enabled ? .black : .white.opacity(0.4))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(enabled ? Theme.brand : Color.white.opacity(0.1), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

struct FantasyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Co se v daný okamžik děje s koly: nejbližší začátek, jinak právě běžící kolo.
struct FantasyRoundClock {
    struct Moment {
        var gameweek: FantasyGameweek?
        /// Sekundy do začátku; `nil`, když žádný další začátek není vyhlášený.
        var left: Int?

        var name: String { gameweek?.name.components(separatedBy: " · ").first ?? "Další kolo" }
        var title: String { left == nil ? name : "\(name) začíná za" }

        var value: String {
            guard let left else { return gameweek == nil ? "Bez termínu" : "Právě běží" }
            let time = String(format: "%02d:%02d:%02d", left % 86_400 / 3600, left % 3600 / 60, left % 60)
            return left >= 86_400 ? "\(left / 86_400) d \(time)" : time
        }

        /// Pro VoiceOver bez sekund, ať se hodnota nečte pořád dokola.
        var spoken: String {
            guard let left else { return value }
            return Duration.seconds(left).formatted(.units(allowed: [.days, .hours, .minutes], width: .wide))
        }
    }

    private let rounds: [(gameweek: FantasyGameweek, start: Date, end: Date?)]

    init(_ gameweeks: [FantasyGameweek]) {
        rounds = gameweeks
            .filter { ["UPCOMING", "OPEN", "LOCKED", "IN_PROGRESS"].contains($0.status) }
            .compactMap { g in FantasyText.date(g.startsAt).map { (g, $0, FantasyText.date(g.endsAt)) } }
            .sorted { $0.start < $1.start }
    }

    func at(_ now: Date) -> Moment {
        if let next = rounds.first(where: { $0.start > now }) {
            return Moment(gameweek: next.gameweek, left: Int(next.start.timeIntervalSince(now).rounded(.up)))
        }
        return Moment(gameweek: rounds.last { now < ($0.end ?? .distantPast) }?.gameweek, left: nil)
    }

    /// Tiká přesně na celé sekundy.
    static var ticks: PeriodicTimelineSchedule {
        .periodic(from: Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down)), by: 1)
    }
}

/// Živý odpočet do začátku kola v horní liště. Po startu sám přejde na další vyhlášené kolo, klepnutí rozbalí podrobnosti.
struct FantasyRoundCountdown: View {
    var gameweeks: [FantasyGameweek]
    var ink: Color
    var openRound: () -> Void
    @State private var expanded = false

    var body: some View {
        let clock = FantasyRoundClock(gameweeks)
        Button { expanded = true } label: {
            TimelineView(FantasyRoundClock.ticks) { context in
                let now = clock.at(context.date)
                VStack(spacing: 0) {
                    Text(now.title).font(.system(size: 10, weight: .bold)).opacity(0.65)
                    Text(now.value)
                        .font(.system(size: 12.5, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy(duration: 0.3), value: now.left)
                }
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(ink)
                .padding(.horizontal, 16)
                .frame(minWidth: 120, minHeight: 44)
                .contentShape(Capsule())
                // Stejné sklo jako ostatní tlačítka v liště
                .glassEffect(.regular.interactive(), in: .capsule)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(now.title)
                .accessibilityValue(now.spoken)
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Zobrazí podrobnosti kola")
        .popover(isPresented: $expanded, arrowEdge: .top) {
            FantasyRoundPopover(clock: clock) {
                expanded = false
                openRound()
            }
            .presentationCompactAdaptation(.popover)
            // Sklo by nad barvou klubu nebylo čitelné
            .presentationBackground(Color(white: 0.1))
        }
    }
}

/// Rozbalený odpočet: dny, hodiny, minuty a sekundy, začátek, uzávěrka sestavy a turnaje kola.
private struct FantasyRoundPopover: View {
    var clock: FantasyRoundClock
    var openRound: () -> Void

    var body: some View {
        TimelineView(FantasyRoundClock.ticks) { context in
            let now = clock.at(context.date)
            VStack(alignment: .leading, spacing: 14) {
                Text(now.left == nil ? "\(now.name): \(now.value.lowercased())" : now.title).font(.headline)
                if let left = now.left {
                    HStack(spacing: 8) {
                        unit(left / 86_400, "dny")
                        unit(left % 86_400 / 3600, "hod")
                        unit(left % 3600 / 60, "min")
                        unit(left % 60, "s")
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(now.spoken)
                }
                if let g = now.gameweek {
                    VStack(spacing: 8) {
                        row("Začátek", FantasyText.deadline(g.startsAt))
                        if now.left != nil { row("Uzávěrka sestavy", FantasyText.deadline(g.deadlineAt)) }
                        if now.left == nil, g.endsAt != nil { row("Konec", FantasyText.deadline(g.endsAt)) }
                    }
                    if let tournaments = g.tournaments, !tournaments.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(tournaments.prefix(3)) { t in
                                Label(t.name, systemImage: "trophy").lineLimit(1)
                            }
                            if tournaments.count > 3 {
                                Text("a další: \(tournaments.count - 3)").foregroundStyle(.secondary)
                            }
                        }
                        .font(.subheadline)
                    }
                } else {
                    Text("Další kolo se objeví, jakmile bude potvrzený termín.")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button("Zobrazit kola", action: openRound)
                    .buttonStyle(FantasyPrimaryButtonStyle())
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .frame(width: 300)
        .environment(\.colorScheme, .dark)
    }

    private func unit(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(String(format: "%02d", value))
                .font(FantasyStyle.display(24))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy(duration: 0.3), value: value)
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold).monospacedDigit()
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}


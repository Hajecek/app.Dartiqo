import SwiftUI

/// Velký portrét bota — fotka v zaobleném rámu, ne oříznutá do drobného kolečka.
struct BotPortrait: View {
    var level: Int
    var size: CGFloat = 96
    var selected = false
    var showsLevelBadge = true

    private var info: BotLevel { BotLevel.get(level) }
    private var corner: CGFloat { max(14, size * 0.22) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(info.photo)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.clear, .clear, Color.black.opacity(0.35)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(
                            selected ? Theme.brand : Color.white.opacity(0.14),
                            lineWidth: selected ? 2.5 : 1
                        )
                )
                .shadow(color: selected ? Theme.brand.opacity(0.35) : .black.opacity(0.25), radius: selected ? 12 : 6, y: 4)

            if showsLevelBadge {
                Text("\(info.id)")
                    .font(.system(size: max(11, size * 0.16), weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, max(6, size * 0.08))
                    .padding(.vertical, max(3, size * 0.04))
                    .background(Theme.brand, in: Capsule())
                    .offset(x: 4, y: 4)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Okraje karuselu do ztracena. Na telefonu končí karty až krajem displeje, tam se nic nemění.
private struct CarouselFade: View {
    var on: Bool

    var body: some View {
        HStack(spacing: 0) {
            if on { LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 40) }
            Rectangle()
            if on { LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 40) }
        }
    }
}

/// Výběr soupeře: hotová úroveň, Adaptive AI, nebo vlastní průměr a double.
struct BotPickerSheet: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case roster, adaptive, custom
        var id: String { rawValue }
        var title: String {
            switch self {
            case .roster: return "Úrovně"
            case .adaptive: return "Adaptive"
            case .custom: return "Vlastní"
            }
        }
        var symbol: String {
            switch self {
            case .roster: return "person.3.fill"
            case .adaptive: return "arrow.triangle.2.circlepath"
            case .custom: return "slider.horizontal.3"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var nameFocused: Bool

    var title: String = "Vyber soupeře"
    var confirmTitle: String = "Potvrdit"
    var adaptiveEnabled: Bool
    var reading: AdaptiveReading
    var onConfirm: (BotChoice) -> Void

    @State private var mode: Mode
    @State private var level: Int
    @State private var style: BotPlayingStyle
    @State private var average: Double
    @State private var checkout: Double
    @State private var stability: Double
    @State private var nerve: Double
    @State private var tactics: Double
    @State private var customName: String
    @State private var customTouched: Bool
    @State private var appeared = false
    @State private var carouselLevel: Int?
    @State private var flipped: Int?
    @State private var scrubbing = false

    init(
        initial: BotChoice = BotChoice(level: 3),
        title: String = "Vyber soupeře",
        confirmTitle: String = "Potvrdit",
        adaptiveEnabled: Bool = true,
        reading: AdaptiveReading = AdaptiveReading(
            legs: 0,
            threeDartAverage: 0,
            first9Average: 0,
            checkoutPercentage: 0,
            dartsPerLeg: 0,
            stability: 0,
            recentWinRate: nil,
            recommendedLevel: AdaptiveBotEngine.fallbackLevel
        ),
        onConfirm: @escaping (BotChoice) -> Void
    ) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.adaptiveEnabled = adaptiveEnabled
        self.reading = reading
        self.onConfirm = onConfirm
        let start: Mode = initial.isCustom ? .custom : (initial.adaptive && adaptiveEnabled ? .adaptive : .roster)
        let seed = BotDifficulty.level(initial.level)
        let played = initial.isCustom
            ? BotProfile.custom(
                average: initial.customAverage ?? seed.targetAverage,
                checkout: initial.customCheckout ?? seed.targetDoubleHit,
                style: initial.style,
                consistency: initial.customConsistency,
                pressure: initial.customPressure,
                intelligence: initial.customIntelligence
            )
            : nil
        _mode = State(initialValue: start)
        _level = State(initialValue: min(BotDifficulty.count, max(1, initial.level)))
        _style = State(initialValue: initial.style)
        _average = State(initialValue: initial.customAverage ?? seed.targetAverage)
        _checkout = State(initialValue: (initial.customCheckout ?? seed.targetDoubleHit) * 100)
        _stability = State(initialValue: (played?.consistency ?? seed.consistency) * 100)
        _nerve = State(initialValue: (played?.pressureResistance ?? seed.pressureResistance) * 100)
        _tactics = State(initialValue: (played?.checkoutIntelligence ?? seed.intelligence) * 100)
        _customName = State(initialValue: initial.customName ?? "Vlastní")
        _customTouched = State(initialValue: initial.isCustom)
    }

    private var motion: Animation? { reduceMotion ? nil : .smooth(duration: 0.28) }
    private var modes: [Mode] { adaptiveEnabled ? Mode.allCases : [.roster, .custom] }
    private var shownLevel: Int {
        switch mode {
        case .roster: return level
        case .adaptive: return reading.recommendedLevel
        case .custom: return BotDifficulty.nearestLevel(forAverage: average)
        }
    }
    private var shown: BotLevel { BotLevel.get(shownLevel) }
    private var averageText: String { average.formatted(.number.precision(.fractionLength(1))) }
    private var checkoutText: String { "\(Int(checkout.rounded())) %" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title.uppercased())
                            .font(.system(size: 13, weight: .semibold))
                            .kerning(1.2)
                            .foregroundStyle(Theme.brand)
                        Text("Vyber soupeře")
                            .font(.system(size: 34, weight: .black).width(.expanded))
                            .kerning(-1)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(.horizontal, 2)
                    .padding(.top, 4)

                    modeBar
                        .padding(.top, 20)
                    // V širokém listu na iPadu bot vlevo a nastavení vpravo, jinak pod sebou.
                    CardColumns(count: { $0 >= 780 ? 2 : 1 }, gap: 32, rowGap: 0) {
                        portrait
                        settings
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 110)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .environment(\.colorScheme, .dark)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Zavřít")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Hotovo") { nameFocused = false }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { confirmBar }
        }
        .presentationDetents([.large])
        // Na iPadu vyšší list, ať je posuvník úrovně vidět hned. Telefon tohle nečte.
        .presentationSizing(.page)
        .presentationDragIndicator(.visible)
        .presentationBackground(.black)
        .onAppear {
            if mode == .adaptive, !adaptiveEnabled { mode = .roster }
            carouselLevel = level
            withAnimation(motion) { appeared = true }
        }
        .onChange(of: carouselLevel) { _, new in
            if let new, new != level { level = new }
        }
        .onChange(of: level) { _, new in
            if flipped != nil { withAnimation(motion) { flipped = nil } }
            if carouselLevel != new {
                withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.2)) { carouselLevel = new }
            }
        }
        .onChange(of: mode) { _, new in
            guard new == .custom, !customTouched else { return }
            let spec = BotDifficulty.level(level)
            average = spec.targetAverage
            checkout = spec.targetDoubleHit * 100
            stability = spec.consistency * 100
            nerve = spec.pressureResistance * 100
            tactics = spec.intelligence * 100
        }
        .sensoryFeedback(.selection, trigger: mode)
        .sensoryFeedback(.selection, trigger: level)
        .sensoryFeedback(.selection, trigger: style)
        .animation(motion, value: level)
        .animation(motion, value: mode)
    }

    private var portrait: some View {
        VStack(alignment: .leading, spacing: 0) {
            if mode == .roster { rosterCarousel } else { hero }
        }
        .padding(.top, 16)
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch mode {
            case .roster: levelScrubber
            case .adaptive: adaptiveGuide
            case .custom: customDials
            }
            if mode != .custom { abilityCard }
            stylePicker
        }
    }

    private var modeBar: some View {
        OptionSwitcher(
            options: modes.map { (id: $0, title: $0.title) },
            selection: mode
        ) { item in
            withAnimation(motion) { mode = item }
        }
    }

    /// Nadpis sekce jako na ostatních obrazovkách.
    private func sectionHeader(_ title: String, value: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
            Spacer(minLength: 8)
            if let value {
                Text(value.uppercased())
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .kerning(1.2)
        .foregroundStyle(.white.opacity(0.42))
        .padding(.horizontal, 5)
        .padding(.top, 30)
        .padding(.bottom, 12)
        .accessibilityAddTraits(.isHeader)
    }

    /// Karta vybraného soupeře: kulatá fotka se žlutým kroužkem, obrovské průsvitné číslo úrovně v pozadí.
    private var hero: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return VStack(spacing: 12) {
            Image(shown.photo)
                .resizable()
                .scaledToFill()
                .frame(width: 132, height: 132)
                .clipShape(Circle())
                .padding(4)
                .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 3))
                .shadow(color: Theme.brand.opacity(0.35), radius: 18)
                .id(shown.photo)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.9)
                .opacity(appeared || reduceMotion ? 1 : 0)
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                heroTitle
                Text(heroSubtitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                HStack(spacing: 4) {
                    Image(systemName: mode == .adaptive ? "sparkles" : mode == .custom ? "slider.horizontal.3" : "cpu")
                        .font(.system(size: 9, weight: .bold))
                    Text("LV \(shownLevel) · Ø \(mode == .custom ? averageText : shown.averageText)")
                        .font(.system(size: 10, weight: .heavy))
                        .kerning(0.6)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                .foregroundStyle(Theme.brand)
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(Theme.brand.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.brand.opacity(0.35), lineWidth: 1))
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .background {
            ZStack(alignment: .topTrailing) {
                Color(white: 0.085)
                RadialGradient(colors: [Theme.brand.opacity(0.18), .clear], center: .top, startRadius: 0, endRadius: 260)
                Text("\(shownLevel)")
                    .font(.system(size: 190, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [Theme.brand.opacity(0.14), Theme.brand.opacity(0)], startPoint: .top, endPoint: .bottom))
                    .offset(x: 14, y: -10)
                    .contentTransition(.numericText())
                    .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
    }

    @ViewBuilder
    private var heroTitle: some View {
        if mode == .custom {
            TextField("Jméno", text: $customName)
                .font(.system(size: 24, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .focused($nameFocused)
                .submitLabel(.done)
                .onChange(of: customName) { _, new in
                    if new.count > 24 { customName = String(new.prefix(24)) }
                }
                .accessibilityLabel("Jméno vlastního bota")
        } else {
            Text(mode == .adaptive ? "Adaptive AI" : shown.persona)
                .font(.system(size: 24, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .contentTransition(.opacity)
        }
    }

    private var heroSubtitle: String {
        switch mode {
        case .roster:
            return "„\(shown.nickname)“"
        case .adaptive:
            return "Úroveň \(shownLevel) · \(shown.persona)"
        case .custom:
            return "Blízko úrovni \(shownLevel) · \(shown.persona)"
        }
    }

    /// Karusel botů: velké karty, které se posouvají prstem a zapadnou na střed.
    /// Sousední karty jsou menší a tmavší, vybraná se zvětší.
    private var rosterCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 14) {
                ForEach(BotLevel.all) { bot in
                    flipCard(bot)
                        .containerRelativeFrame(.horizontal)
                        .id(bot.id)
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content
                                .scaleEffect(phase.isIdentity ? 1 : 0.8)
                                .opacity(phase.isIdentity ? 1 : 0.4)
                                .blur(radius: phase.isIdentity ? 0 : 1.5)
                                .offset(y: abs(phase.value) * 18)
                                .rotation3DEffect(.degrees(phase.value * -28), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                        }
                        .onTapGesture {
                            if bot.id == level {
                                // Klepnutí na vybranou kartu ji otočí a ukáže čísla.
                                withAnimation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.25)) {
                                    flipped = flipped == bot.id ? nil : bot.id
                                }
                            } else {
                                withAnimation(motion) { level = bot.id }
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(bot.persona), úroveň \(bot.id), průměr \(bot.averageText)")
                        .accessibilityAddTraits(bot.id == level ? .isSelected : [])
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, 82, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $carouselLevel, anchor: .center)
        // V širokém listu zůstane karta na šířku telefonu a sousední karty u kraje mizí.
        .mask { CarouselFade(on: UIDevice.current.userInterfaceIdiom == .pad) }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, -20)
        .frame(height: 360)
        .overlay(alignment: .bottom) {
            Text(flipped == level ? "Klepni a otoč zpátky" : "Táhni do stran · klepni na kartu pro čísla")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.35))
                .contentTransition(.opacity)
                .offset(y: 22)
        }
        .padding(.bottom, 14)
    }

    /// Karta, která se po klepnutí otočí a na rubu ukáže čísla bota.
    private func flipCard(_ bot: BotLevel) -> some View {
        let isFlipped = flipped == bot.id
        return ZStack {
            botCard(bot, selected: bot.id == level)
                .opacity(isFlipped ? 0 : 1)
            botCardBack(bot)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(isFlipped ? 1 : 0)
        }
        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
    }

    private func botCardBack(_ bot: BotLevel) -> some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        let rows: [(String, String, String)] = [
            ("chart.bar.fill", "Průměr", bot.averageText),
            ("scope", "Na double", bot.checkoutText),
            ("flame.fill", "180", bot.maxVisitText),
            ("timer", "Tempo", bot.throwTempoText)
        ]
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(bot.photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 2))
                VStack(alignment: .leading, spacing: 2) {
                    Text(bot.persona)
                        .font(.system(size: 15, weight: .heavy).width(.expanded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("LV \(bot.id) · \(bot.name)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.brand)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .padding(.bottom, 14)
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 10) {
                    Image(systemName: row.0)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.brand)
                        .frame(width: 20)
                    Text(row.1)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer(minLength: 8)
                    Text(row.2)
                        .font(.system(size: 15, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(height: 44)
                .overlay(alignment: .bottom) {
                    if index < rows.count - 1 {
                        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            ZStack {
                Color(white: 0.085)
                RadialGradient(colors: [Theme.brand.opacity(0.16), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 260)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Theme.brand.opacity(0.5), lineWidth: 1.5))
    }

    private func botCard(_ bot: BotLevel, selected: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        return VStack(spacing: 10) {
            Image(bot.photo)
                .resizable()
                .scaledToFill()
                .frame(width: 128, height: 128)
                .clipShape(Circle())
                .padding(4)
                .overlay(Circle().strokeBorder(selected ? Theme.brand : Color.white.opacity(0.2), lineWidth: 3))
                .shadow(color: Theme.brand.opacity(selected ? 0.4 : 0), radius: 18)
                .accessibilityHidden(true)
            Text(bot.persona)
                .font(.system(size: 22, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text("„\(bot.nickname)“")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            HStack(spacing: 4) {
                Image(systemName: "cpu")
                    .font(.system(size: 9, weight: .bold))
                Text("LV \(bot.id) · Ø \(bot.averageText)")
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(0.6)
                    .monospacedDigit()
            }
            .foregroundStyle(Theme.brand)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(Theme.brand.opacity(0.14), in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.brand.opacity(0.35), lineWidth: 1))
            Text(bot.name.uppercased())
                .font(.system(size: 10, weight: .bold))
                .kerning(1)
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack(alignment: .topTrailing) {
                Color(white: 0.085)
                RadialGradient(colors: [Theme.brand.opacity(selected ? 0.2 : 0.08), .clear], center: .top, startRadius: 0, endRadius: 240)
                Text("\(bot.id)")
                    .font(.system(size: 170, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [Theme.brand.opacity(0.14), Theme.brand.opacity(0)], startPoint: .top, endPoint: .bottom))
                    .offset(x: 12, y: -8)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(selected ? Theme.brand.opacity(0.5) : Color.white.opacity(0.06), lineWidth: selected ? 1.5 : 1))
        .contentShape(shape)
    }

    /// Posuvník úrovní 1–20. Táhnutím nebo klepnutím přeskočíš na libovolnou úroveň.
    private var levelScrubber: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("Úroveň", value: "\(level) z \(BotDifficulty.count)")
            VStack(spacing: 12) {
                GeometryReader { geo in
                    let count = BotDifficulty.count
                    let step = geo.size.width / CGFloat(count)
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(1...count, id: \.self) { value in
                            let on = value == level
                            let past = value < level
                            Capsule()
                                .fill(on ? difficultyColor(value) : (past ? difficultyColor(value).opacity(0.55) : Color.white.opacity(0.16)))
                                .frame(width: on ? 8 : 5, height: on ? 40 : 14 + CGFloat(value) * 0.9)
                                .shadow(color: on ? difficultyColor(value).opacity(0.6) : .clear, radius: 6)
                                .frame(width: step)
                        }
                    }
                    .frame(height: 44, alignment: .bottom)
                    .contentShape(Rectangle())
                    .overlay(alignment: .bottomLeading) {
                        // Bublina s botem, která jede nad prstem.
                        VStack(spacing: 3) {
                            Image(BotLevel.get(level).photo)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 40, height: 40)
                                .clipShape(Circle())
                                .overlay(Circle().strokeBorder(difficultyColor(level), lineWidth: 2))
                            Text("\(level)")
                                .font(.system(size: 12, weight: .black).monospacedDigit())
                                .foregroundStyle(.black)
                                .frame(minWidth: 24, minHeight: 18)
                                .background(difficultyColor(level), in: Capsule())
                        }
                        .padding(6)
                        .background(Color(white: 0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
                        .offset(x: step * (CGFloat(level) - 0.5) - 32, y: -56)
                        .scaleEffect(scrubbing ? 1 : 0.4, anchor: .bottom)
                        .opacity(scrubbing ? 1 : 0)
                        .animation(.spring(duration: 0.3, bounce: 0.35), value: scrubbing)
                        .animation(.snappy(duration: 0.18), value: level)
                        .allowsHitTesting(false)
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { drag in
                                if !scrubbing { scrubbing = true }
                                let value = min(count, max(1, Int(drag.location.x / step) + 1))
                                if value != level {
                                    withAnimation(.snappy(duration: 0.2)) { level = value }
                                }
                            }
                            .onEnded { _ in scrubbing = false }
                    )
                }
                .frame(height: 44)
                .accessibilityElement()
                .accessibilityLabel("Úroveň")
                .accessibilityValue("\(level)")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: level = min(BotDifficulty.count, level + 1)
                    case .decrement: level = max(1, level - 1)
                    @unknown default: break
                    }
                }
                HStack {
                    Label("Nováček", systemImage: "tortoise.fill")
                        .foregroundStyle(difficultyColor(1))
                    Spacer()
                    Text(scrubbing ? BotLevel.get(level).persona : "Táhni prstem")
                        .foregroundStyle(.white.opacity(0.5))
                        .contentTransition(.opacity)
                    Spacer()
                    Label("Profík", systemImage: "hare.fill")
                        .labelStyle(TrailingIconLabelStyle())
                        .foregroundStyle(difficultyColor(BotDifficulty.count))
                }
                .font(.system(size: 11, weight: .semibold))
            }
            .padding(16)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(cardStroke(24))
        }
    }

    private var adaptiveGuide: some View {
        VStack(alignment: .leading, spacing: 0) {
        sectionHeader("Jak se úroveň vybírá")
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                guideRow("list.bullet", "Bere až 20 posledních dokončených legů ve hře X01.")
                guideRow("chart.bar.fill", "Základem je tříšipkový průměr. Když je prvních devět šipek aspoň o 10 bodů výš, čtvrtina úrovně vychází z nich.")
                guideRow("arrow.up.arrow.down", "U vyrovnané série přidá úroveň od 60 % výher a ubere ji do 35 % výher v těch samých legách.")
                guideRow("waveform.path", "Rozptyl průměrů nad 18 bodů ten posun vynechá, ať jeden rozkolísaný večer neposadí mnohem silnějšího soupeře.")
                guideRow("lock.fill", "Úroveň se určí před zápasem a během něj zůstane stejná. Příště se spočítá znovu.")
            }
            readingSummary
        }
        .padding(16)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(cardStroke(24))
        }
    }

    @ViewBuilder
    private var readingSummary: some View {
        if reading.legs >= 3 {
            VStack(alignment: .leading, spacing: 8) {
                Text("Z tvých posledních \(reading.legs) legů")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                HStack(spacing: 8) {
                    statChip("Průměr", reading.threeDartAverage.formatted(.number.precision(.fractionLength(1))))
                    statChip("Zavírání", "\(Int(reading.checkoutPercentage.rounded())) %")
                    statChip("Úroveň", "\(reading.recommendedLevel)")
                }
                if let rate = reading.recentWinRate {
                    Text("Výhry v těch legách \(Int((rate * 100).rounded())) %.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Text("Dokončené X01 legy: \(reading.legs). Od tří legů se úroveň odvíjí od tvého průměru. Do té doby nastoupí úroveň \(AdaptiveBotEngine.fallbackLevel).")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func guideRow(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.brand)
                .frame(width: 24, height: 24)
                .background(Theme.brand.opacity(0.14), in: Circle())
            Text(text)
                .font(.caption)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var customDials: some View {
        VStack(alignment: .leading, spacing: 0) {
        sectionHeader("Přesné nastavení")
        VStack(alignment: .leading, spacing: 18) {
            dial(
                title: "Průměr",
                value: averageText,
                caption: "Cíl na tři šipky. Jednotlivá kola se od něj odchýlí.",
                range: "\(Int(BotDifficulty.minimumAverage))–\(Int(BotDifficulty.maximumAverage))",
                canDecrease: average > BotDifficulty.minimumAverage,
                canIncrease: average < BotDifficulty.maximumAverage,
                decrease: { touchCustom(); average = max(BotDifficulty.minimumAverage, average - 0.5) },
                increase: { touchCustom(); average = min(BotDifficulty.maximumAverage, average + 0.5) }
            ) {
                Slider(value: $average, in: BotDifficulty.minimumAverage...BotDifficulty.maximumAverage, step: 0.5) { editing in
                    if editing { touchCustom() }
                }
                .tint(Theme.brand)
                .accessibilityLabel("Průměr")
                .accessibilityValue(averageText)
            }
            dial(
                title: "Zavírání",
                value: checkoutText,
                caption: "Úspěšnost double, na který bot míří. Sto procent skoro nezaváhá.",
                range: "2–100 %",
                canDecrease: checkout > 2,
                canIncrease: checkout < 100,
                decrease: { touchCustom(); checkout = max(2, checkout - 1) },
                increase: { touchCustom(); checkout = min(100, checkout + 1) }
            ) {
                Slider(value: $checkout, in: 2...100, step: 1) { editing in
                    if editing { touchCustom() }
                }
                .tint(Theme.brand)
                .accessibilityLabel("Úspěšnost double")
                .accessibilityValue(checkoutText)
            }
            percentSlider("Stabilita", value: $stability, caption: "Jak moc se po sobě jdoucí kola podobají.")
            percentSlider("Nervy", value: $nerve, caption: "Jak drží rozptyl, když je zavření blízko.")
            percentSlider("Taktika", value: $tactics, caption: "Jak čistě si staví zavření a vybírá double.")
        }
        .padding(16)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(cardStroke(24))
        }
    }

    private func touchCustom() {
        customTouched = true
    }

    private func dial<Control: View>(
        title: String,
        value: String,
        caption: String,
        range: String,
        canDecrease: Bool,
        canIncrease: Bool,
        decrease: @escaping () -> Void,
        increase: @escaping () -> Void,
        @ViewBuilder control: () -> Control
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text(value)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
            }
            HStack(spacing: 10) {
                nudge("minus", enabled: canDecrease, action: decrease)
                control()
                nudge("plus", enabled: canIncrease, action: increase)
            }
            HStack {
                Text(caption)
                Spacer(minLength: 8)
                Text(range)
                    .monospacedDigit()
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }

    private func nudge(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .frame(width: 32, height: 32)
                .foregroundStyle(enabled ? Color.white : Color.white.opacity(0.25))
                .background(Color.white.opacity(enabled ? 0.1 : 0.04), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    /// Barva obtížnosti: zelená u nováčka, přes žlutou až po červenou u profíka.
    private func difficultyColor(_ value: Int) -> Color {
        let t = Double(value - 1) / Double(max(1, BotDifficulty.count - 1))
        return Color(hue: 0.33 * (1 - t), saturation: 0.85, brightness: 0.98)
    }

    /// Schopnosti jako kruhové ukazatele. Při změně úrovně se plynule dotočí.
    private var abilityCard: some View {
        let spec = BotDifficulty.level(shownLevel)
        let span = BotDifficulty.maximumAverage - BotDifficulty.minimumAverage
        return VStack(alignment: .leading, spacing: 0) {
            sectionHeader("Schopnosti")
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    abilityRing("Skóre", symbol: "chart.bar.fill",
                                fraction: (spec.targetAverage - BotDifficulty.minimumAverage) / span,
                                value: spec.targetAverage.formatted(.number.precision(.fractionLength(1))), large: true)
                    abilityRing("Zavírání", symbol: "scope",
                                fraction: spec.targetDoubleHit,
                                value: "\(Int((spec.targetDoubleHit * 100).rounded())) %", large: true)
                }
                HStack(spacing: 12) {
                    abilityRing("Stabilita", symbol: "waveform.path", fraction: spec.consistency, value: "\(Int((spec.consistency * 100).rounded()))")
                    abilityRing("Nervy", symbol: "bolt.heart.fill", fraction: spec.pressureResistance, value: "\(Int((spec.pressureResistance * 100).rounded()))")
                    abilityRing("Taktika", symbol: "brain.head.profile", fraction: spec.intelligence, value: "\(Int((spec.intelligence * 100).rounded()))")
                }
            }
            Text("Vlastní bot umí tyhle osy nastavit zvlášť. Zavírání jde až na 100 %.")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.35))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 5)
                .padding(.top, 10)
        }
    }

    private func abilityRing(_ title: String, symbol: String, fraction: Double, value: String, large: Bool = false) -> some View {
        let size: CGFloat = large ? 92 : 66
        let clamped = min(1, max(0, fraction))
        return VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: large ? 9 : 7)
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(
                        AngularGradient(colors: [Theme.brand.opacity(0.55), Theme.brand], center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * clamped)),
                        style: StrokeStyle(lineWidth: large ? 9 : 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Theme.brand.opacity(0.35), radius: 6)
                Text(value)
                    .font(.system(size: large ? 20 : 15, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 10)
                    .contentTransition(.numericText())
            }
            .frame(width: size, height: size)
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(cardStroke(22))
        .animation(reduceMotion ? nil : .spring(duration: 0.55, bounce: 0.2), value: clamped)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value)")
    }

    private func meter(_ title: String, fraction: Double, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption.weight(.bold))
                Spacer()
                Text(value)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(Theme.brand)
                        .frame(width: max(4, geo.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(height: 7)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value)")
    }

    private func percentSlider(_ title: String, value: Binding<Double>, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("\(Int(value.wrappedValue.rounded()))")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
            }
            Slider(value: value, in: 0...100, step: 1) { editing in
                if editing { touchCustom() }
            }
            .tint(Theme.brand)
            .accessibilityLabel(title)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var stylePicker: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("Herní styl", value: style.title)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(BotPlayingStyle.allCases) { item in
                    Button {
                        withAnimation(motion) { style = item }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(style == item ? Color.black : .white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(styleDetail(item))
                                .font(.system(size: 11))
                                .foregroundStyle(style == item ? Color.black.opacity(0.65) : .white.opacity(0.5))
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .frame(maxHeight: .infinity, alignment: .topLeading)
                        .background(style == item ? Theme.brand : Color(white: 0.085), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(style == item ? 0 : 0.06), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(style == item ? .isSelected : [])
                }
            }
            Text(styleNote)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.35))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 5)
                .padding(.top, 10)
        }
    }

    private func styleDetail(_ item: BotPlayingStyle) -> String {
        guard mode == .custom else { return item.detail }
        switch item {
        case .scoringSpecialist: return "Míří na vysoké skóre a míň řeší stavbu zavření."
        case .checkoutSpecialist: return "Staví si zavření a drží se oblíbených doublů."
        default: return item.detail
        }
    }

    private var styleNote: String {
        switch mode {
        case .roster:
            return "Stejná úroveň může hrát jinak. Styl posouvá skóre, double, výkyvy a stavbu zavření."
        case .adaptive:
            return "Úroveň volí Adaptive AI. Styl k ní přidáš ty a v zápasu zůstane."
        case .custom:
            return "Průměr, zavírání, stabilita, nervy a taktika drží nastavená čísla. Styl mění, na co bot míří a jak si staví zavření."
        }
    }

    private func stepButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .frame(width: 32, height: 32)
                .foregroundStyle(enabled ? Color.white : Color.white.opacity(0.25))
                .background(Color.white.opacity(enabled ? 0.1 : 0.04), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func statChip(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 6)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(cardStroke(16))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    private func cardStroke(_ radius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
    }

    private var confirmBar: some View {
        GlassEffectContainer(spacing: 10) {
            Button {
                onConfirm(confirmedChoice)
                dismiss()
            } label: {
                Text(confirmTitle)
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(Theme.brand).interactive(), in: Capsule())
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    private var confirmedChoice: BotChoice {
        switch mode {
        case .roster:
            return BotChoice(level: level, style: style)
        case .adaptive:
            return BotChoice(level: reading.recommendedLevel, style: style, adaptive: true)
        case .custom:
            return BotChoice(
                level: shownLevel,
                style: style,
                customAverage: average,
                customCheckout: checkout / 100,
                customName: customName,
                customConsistency: stability / 100,
                customPressure: nerve / 100,
                customIntelligence: tactics / 100
            )
        }
    }
}

#if DEBUG
#Preview {
    BotPickerSheet(
        initial: BotChoice(level: 5),
        reading: AdaptiveReading(
            legs: 8,
            threeDartAverage: 52,
            first9Average: 64,
            checkoutPercentage: 28,
            dartsPerLeg: 22,
            stability: 9,
            recentWinRate: 0.62,
            recommendedLevel: 8
        ),
        onConfirm: { _ in }
    )
    .preferredColorScheme(.dark)
}
#endif

/// Popisek s ikonou vpravo od textu.
private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}

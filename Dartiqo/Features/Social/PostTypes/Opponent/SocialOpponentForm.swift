import SwiftUI

/// Texty formuláře „Hledám soupeře“ na jednom místě (texty karty jsou v `SocialOpponentCopy`).
enum SocialOpponentFormCopy {
    static let composerTitle = "Hledám soupeře"
    static let placeholder = "Chceš k tomu něco napsat?"
    static let dockTitle = "Soupeř"
    static let icon = "person.2.fill"
    static let where_ = "Kde"
    static let mode = "Režim"
    static let rules = "Pravidla"
    static let length = "Délka"
    static let format = "Formát"
    static let legs = "Legy"
    static let sets = "Sety"
    static let level = "Úroveň"
    static let anyLevel = "Jakákoli úroveň"
    static let levelFrom = "Průměr od"
    static let levelTo = "Průměr do"
    static let when = "Termín"
    static let offlineHint = "Místo přidáš přes Lokalitu v liště"
    static let onlineHint = "Online se hraje jen X01. Hru založíš po domluvě."
}

extension SocialOpponentDraft {
    static let levelStep = 5
    /// Rozsah úrovně po zapnutí (stepper pak jde po pětkách).
    static let defaultLevel = (min: 30, max: 60)

    /// Pravidla zápasu pro `GameConfig.summary` a náhled.
    var config: GameConfig {
        GameConfig(mode: mode, startingScore: startingScore, outRule: outRule, legsToWin: legsToWin, setsToWin: setsToWin, format: format)
    }

    /// Nezměněný formulář: stejný jako výchozí. Výchozí termín se počítá podle času, proto se bere
    /// jako výchozí i ten, který mezitím vypršel (hráč ho z pickeru zvolit nemohl).
    func isDefault(now: Date = .now) -> Bool {
        var base = SocialOpponentDraft()
        let defaultAt = Self.defaultAt(now: now)
        if at == defaultAt || at < now.addingTimeInterval(-Double(Self.pastToleranceMinutes) * 60) { base.at = at }
        return self == base
    }

    /// Online smí jen X01: zapnutí přepne režim, vypnutí režim nechá (X01 je platný offline i online).
    mutating func setOnline(_ value: Bool) {
        online = value
        if value { mode = .x01 }
    }

    /// Délka přes pravidla z Hrát, ať jsou sety a legy v mezích a Best of má vždy lichý počet.
    mutating func applyLength(format: MatchFormat, setsShown: Int, legsShown: Int) {
        var config = config
        config.apply(format: format, setsShown: setsShown, legsShown: legsShown)
        self.format = config.format
        legsToWin = config.legsToWin
        setsToWin = config.setsToWin
    }

    /// Rozsah úrovně: nebo oba nil (jakákoli), nebo oba v 0…180 a min ≤ max.
    mutating func setLevel(min: Int?, max: Int?) {
        guard let min, let max else {
            levelMin = nil
            levelMax = nil
            return
        }
        let range = Self.levelRange
        let low = Swift.min(Swift.max(min, range.lowerBound), range.upperBound)
        let high = Swift.min(Swift.max(max, range.lowerBound), range.upperBound)
        levelMin = Swift.min(low, high)
        levelMax = Swift.max(low, high)
    }

    /// Termín, který už je v minulosti (mimo toleranci), se vrátí na výchozí.
    mutating func refreshAt(now: Date = .now) {
        if at < now.addingTimeInterval(-Double(Self.pastToleranceMinutes) * 60) { at = Self.defaultAt(now: now) }
    }

    /// Nabídka tak, jak ji ve feedu hned po zveřejnění vidí cizí hráč: otevřená, nikdo se nenabídl.
    func previewSearch() -> SocialOpponentSearch {
        SocialOpponentSearch(
            mode: mode, startingScore: mode == .x01 ? startingScore : nil, outRule: mode == .x01 ? outRule : nil,
            legsToWin: legsToWin, setsToWin: setsToWin, format: format, online: online,
            levelMin: levelMin, levelMax: levelMax, at: SocialDate.iso(at), status: .open, offers: 0,
            myStatus: nil, applicants: [], opponent: nil, lobbyCode: nil
        )
    }
}

/// Formulář druhu Hledám soupeře: text příspěvku je nepovinný, pod ním online/offline, režim a pravidla,
/// délka, úroveň a termín. `draft.opponent` se při příchodu vyplní výchozími hodnotami (výchozí formulář je platný)
/// a při odchodu s nedotčeným formulářem zase zmizí.
struct SocialOpponentForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    /// Text příspěvku má nejvýš 500 znaků (kostra podle toho hlídá text).
    static let bodyLimit = 500

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .opponent, icon: SocialOpponentFormCopy.icon, title: SocialOpponentFormCopy.dockTitle) { isEdited($0) }
    ]

    /// Text je nepovinný, platnost drží formulář.
    static func isValid(_ draft: SocialDraft) -> Bool {
        (draft.opponent ?? SocialOpponentDraft()).isValid
    }

    static func placeholder(_ draft: SocialDraft) -> String { SocialOpponentFormCopy.placeholder }

    static func hasContent(_ draft: SocialDraft) -> Bool { isEdited(draft) }

    private static func isEdited(_ draft: SocialDraft) -> Bool {
        guard let opponent = draft.opponent else { return false }
        return !opponent.isDefault()
    }

    private var value: SocialOpponentDraft { draft.opponent ?? SocialOpponentDraft() }

    private func update(_ change: (inout SocialOpponentDraft) -> Void) {
        var new = value
        change(&new)
        // Nic, co se rovná výchozímu, se nepočítá jako úprava (klepnutí na výchozí volbu nic nemění).
        if new != value { draft.opponent = new }
    }

    /// Vše, co se mění klepnutím na volbu (ne text a ne termín): jedna haptika na jedno klepnutí.
    private struct SelectionKey: Equatable {
        var online: Bool
        var mode: GameMode
        var startingScore: Int
        var outRule: OutRule
        var format: MatchFormat
        var legs: Int
        var sets: Int
        var levelMin: Int?
        var levelMax: Int?
    }

    /// Změny, které mění rozložení formuláře (jen ty se animují).
    private struct Structure: Equatable {
        var online: Bool
        var mode: GameMode
        var hasLevel: Bool
    }

    private var selectionKey: SelectionKey {
        SelectionKey(
            online: value.online, mode: value.mode, startingScore: value.startingScore, outRule: value.outRule,
            format: value.format, legs: value.legsToWin, sets: value.setsToWin, levelMin: value.levelMin, levelMax: value.levelMax
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            whereSection
            modeSection
            if value.mode == .x01 { rulesSection }
            if value.mode == .x01 || value.mode == .cricket { lengthSection }
            levelSection
            whenSection
            summary
        }
        .tint(Theme.opponent)
        .animation(
            reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85),
            value: Structure(online: value.online, mode: value.mode, hasLevel: value.levelMin != nil)
        )
        .sensoryFeedback(.selection, trigger: selectionKey)
        .onChange(of: action) { _, new in handle(new) }
        .onChange(of: scenePhase) { _, phase in if phase == .active { refreshStale() } }
        .task {
            // Otevřený composer termín po čase prošvihne: každou minutu se prošlý termín vrátí na výchozí.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                refreshStale()
            }
        }
        .onAppear {
            handle(action)
            prepare()
        }
        .onDisappear {
            if draft.opponent?.isDefault() == true { draft.opponent = nil }
        }
    }

    /// Prázdný draft dostane výchozí nabídku (aby šla odeslat bez dotyku), prošlý termín se vrátí na výchozí.
    private func prepare() {
        if draft.opponent == nil { draft.opponent = SocialOpponentDraft() }
        var new = value
        new.refreshAt()
        if new != value { draft.opponent = new }
    }

    private func refreshStale() {
        guard draft.opponent != nil else { return }
        var new = value
        new.refreshAt()
        if new != value { draft.opponent = new }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        _ = action
    }

    // MARK: Online / offline

    private var whereSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.where_, icon: "location.fill")
            segments(
                [(true, SocialOpponentCopy.online), (false, SocialOpponentCopy.offline)],
                selected: value.online
            ) { online in update { $0.setOnline(online) } }
            hint(value.online ? SocialOpponentFormCopy.onlineHint : SocialOpponentFormCopy.offlineHint)
        }
    }

    // MARK: Režim

    private var modeSection: some View {
        // Online jde jen X01, ostatní režimy se skryjí.
        let modes = value.online ? [GameMode.x01] : GameMode.allCases
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.mode, icon: "list.bullet")
            // Pevná mřížka (ne líná): výška se při skrytí dlaždic hned přepočítá a ScrollView ji nezastará.
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: modes.count, by: 2)), id: \.self) { start in
                    GridRow {
                        modeTile(modes[start])
                        if start + 1 < modes.count { modeTile(modes[start + 1]) } else { Color.clear.frame(height: 0) }
                    }
                }
            }
        }
    }

    private func modeTile(_ mode: GameMode) -> some View {
        let selected = value.mode == mode
        return Button { update { $0.mode = mode } } label: {
            HStack(spacing: 8) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(selected ? Theme.opponent : .white.opacity(0.6))
                    .frame(width: 22)
                Text(mode.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(selected ? 1 : 0.8))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(selected ? Theme.opponent.opacity(0.16) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Theme.opponent : .clear, lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Pravidla X01

    private var rulesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.rules, icon: "target")
            segments(
                SocialOpponentDraft.startingScores.map { ($0, "\($0)") },
                selected: value.startingScore
            ) { score in update { $0.startingScore = score } }
            segments(
                OutRule.allCases.map { ($0, $0.shortTitle) },
                selected: value.outRule
            ) { rule in update { $0.outRule = rule } }
            hint(value.outRule.detail)
        }
    }

    // MARK: Délka

    private var lengthSection: some View {
        let config = value.config
        let bestOf = config.format == .bestOf
        let stepSize = bestOf ? 2 : 1
        let legBinding = Binding<Int>(
            get: { config.shownLegs },
            set: { new in update { $0.applyLength(format: $0.format, setsShown: config.shownSets, legsShown: new) } }
        )
        let setBinding = Binding<Int>(
            get: { config.shownSets },
            set: { new in update { $0.applyLength(format: $0.format, setsShown: new, legsShown: config.shownLegs) } }
        )
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.length, icon: "flag.checkered")
            segments(
                MatchFormat.allCases.map { ($0, $0.title) },
                selected: value.format
            ) { format in
                update { $0.applyLength(format: format, setsShown: config.shownSets, legsShown: config.shownLegs) }
            }
            stepperRow(SocialOpponentFormCopy.legs, value: legBinding, range: 1...(bestOf ? 15 : 11), step: stepSize)
            stepperRow(SocialOpponentFormCopy.sets, value: setBinding, range: 1...(bestOf ? 13 : 11), step: stepSize)
            hint(config.lengthDetail)
        }
    }

    // MARK: Úroveň

    private var levelSection: some View {
        let any = value.levelMin == nil || value.levelMax == nil
        let low = value.levelMin ?? SocialOpponentDraft.defaultLevel.min
        let high = value.levelMax ?? SocialOpponentDraft.defaultLevel.max
        let anyBinding = Binding<Bool>(
            get: { any },
            set: { new in
                update {
                    if new { $0.setLevel(min: nil, max: nil) } else {
                        $0.setLevel(min: SocialOpponentDraft.defaultLevel.min, max: SocialOpponentDraft.defaultLevel.max)
                    }
                }
            }
        )
        let step = SocialOpponentDraft.levelStep
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.level, icon: "chart.bar.fill")
            Toggle(SocialOpponentFormCopy.anyLevel, isOn: anyBinding)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .colorScheme(.dark)
            if !any {
                stepperRow(
                    SocialOpponentFormCopy.levelFrom,
                    value: Binding(get: { low }, set: { new in update { $0.setLevel(min: new, max: high) } }),
                    range: SocialOpponentDraft.levelRange.lowerBound...high, step: step
                )
                .transition(.opacity)
                stepperRow(
                    SocialOpponentFormCopy.levelTo,
                    value: Binding(get: { high }, set: { new in update { $0.setLevel(min: low, max: new) } }),
                    range: low...SocialOpponentDraft.levelRange.upperBound, step: step
                )
                .transition(.opacity)
            }
        }
    }

    // MARK: Termín

    private var whenSection: some View {
        let now = Date.now
        let limit = now.addingTimeInterval(Double(SocialOpponentDraft.maxDays) * 86_400)
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialOpponentFormCopy.when, icon: "calendar")
            DatePicker(
                SocialOpponentFormCopy.when,
                selection: Binding(get: { value.at }, set: { new in update { $0.at = new } }),
                in: now...limit,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact)
            .labelsHidden()
            .environment(\.locale, Locale(identifier: "cs_CZ"))
            .colorScheme(.dark)
            .tint(Theme.opponent)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: Souhrn

    private var summary: some View {
        Label(value.config.summary, systemImage: "person.2.fill")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.opponent)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Společné

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white.opacity(0.45))
    }

    private func stepperRow(_ title: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int) -> some View {
        Stepper(value: value, in: range, step: step) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                Text("\(value.wrappedValue)")
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .colorScheme(.dark)
    }

    /// Kapsle s výběrem jedné hodnoty, stejný styl jako u výzvy.
    private func segments<T: Hashable>(_ options: [(T, String)], selected: T, onSelect: @escaping (T) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = option.0 == selected
                Button { onSelect(option.0) } label: {
                    Text(option.1)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(isSelected ? .black : .white.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background {
                            if isSelected { Capsule().fill(Theme.opponent) }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(.white.opacity(0.06), in: Capsule())
    }
}

#Preview("Formulář Hledám soupeře") {
    @Previewable @State var draft = SocialDraft(kind: .findOpponent, body: "")
    @Previewable @State var action: SocialComposerAction?
    ScrollView {
        VStack(spacing: 20) {
            SocialOpponentForm(draft: $draft, action: $action)
            SocialOpponentCard(
                post: {
                    var post = SocialPost(id: "p", cursor: 0, kind: .findOpponent, body: draft.body, createdAt: SocialDate.iso(.now),
                                          author: SocialAuthor(publicId: "u", username: "michal", first: "Michal", last: "H.", photo: nil),
                                          mine: false, hidden: false, likes: 0, comments: 0, liked: false)
                    post.opponent = (draft.opponent ?? SocialOpponentDraft()).previewSearch()
                    return post
                }(),
                search: (draft.opponent ?? SocialOpponentDraft()).previewSearch()
            )
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}

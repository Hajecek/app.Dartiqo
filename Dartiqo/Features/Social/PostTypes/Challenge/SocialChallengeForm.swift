import SwiftUI

/// Texty formuláře výzvy na jednom místě.
enum SocialChallengeFormCopy {
    static let composerTitle = "Nová výzva"
    static let placeholder = "Jak se výzva jmenuje?"
    static let titleLabel = "Název výzvy"
    static let discipline = "Disciplína"
    static let format = "Formát"
    static let goal = "Cíl"
    static let start = "Začátek"
    static let now = "Teď"
    static let date = "Datum"
    static let duration = "Délka"
    static let description = "Popis (volitelný)"
    static let dockTitle = "Výzva"
    static let icon = "flag.checkered"

    static func goalHint(_ discipline: SocialChallenge.Discipline) -> String {
        discipline == .legDarts ? "Splní, kdo to dá nejvýš tak." : "Splní, kdo cíl dosáhne."
    }

    static func days(_ days: Int) -> String {
        switch days {
        case 1: "1 den"
        case 2, 3, 4: "\(days) dny"
        default: "\(days) dní"
        }
    }

    static func summary(from: String, to: String) -> String { "Výzva poběží od \(from) do \(to)." }
}

extension SocialChallengeDraft {
    /// Rozumný cíl při přepnutí disciplíny.
    static func defaultGoal(_ discipline: SocialChallenge.Discipline) -> Double {
        switch discipline {
        case .average: 60
        case .oneEighties: 10
        case .checkout: 100
        case .legDarts: 30
        case .wins: 5
        }
    }

    /// Krok steppera cíle (průměr po půlce, ostatní po jedné).
    static func goalStep(_ discipline: SocialChallenge.Discipline) -> Double { discipline == .average ? 0.5 : 1 }

    /// Konec výzvy podle začátku (nil = teď) a délky.
    func endDate(now: Date = .now) -> Date {
        (startsAt ?? now).addingTimeInterval(Double(days) * 86_400)
    }

    /// Výzva tak, jak se ukáže ve feedu hned po zveřejnění: běží (nebo čeká na začátek), nikdo se nezapojil.
    func previewChallenge(now: Date = .now) -> SocialChallenge {
        let start = startsAt ?? now
        return SocialChallenge(
            discipline: discipline, format: effectiveFormat,
            goal: effectiveFormat == .goal ? roundedGoal : nil,
            description: trimmedDescription.isEmpty ? nil : trimmedDescription,
            startsAt: SocialDate.iso(start), endsAt: SocialDate.iso(endDate(now: now)),
            ended: false, participants: 0, completed: 0, joined: false, me: nil, top: []
        )
    }
}

/// Formulář druhu Výzva: název je text v kostře, pod ním disciplína, formát (u cíle i hodnota),
/// začátek, délka a popis. `draft.challenge` se při příchodu vyplní výchozími hodnotami
/// (výchozí formulář je platný) a při odchodu s nedotčeným formulářem zase zmizí.
struct SocialChallengeForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Formát, který si autor u disciplíny zvolil sám (při přepnutí disciplíny se vrátí).
    @State private var pickedFormats: [SocialChallenge.Discipline: SocialChallenge.Format] = [:]
    /// Naposledy zvolené datum začátku (po přepnutí na Teď a zpět se vrátí).
    @State private var lastDate: Date?

    /// Název výzvy má nejvýš 100 znaků (kostra podle toho hlídá text).
    static let titleLimit = 100

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .challenge, icon: SocialChallengeFormCopy.icon, title: SocialChallengeFormCopy.dockTitle) { isEdited($0) }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        !draft.trimmedBody.isEmpty && (draft.challenge ?? SocialChallengeDraft()).isValid
    }

    static func placeholder(_ draft: SocialDraft) -> String { SocialChallengeFormCopy.placeholder }

    static func hasContent(_ draft: SocialDraft) -> Bool { isEdited(draft) }

    /// Formulář se liší od výchozího.
    private static func isEdited(_ draft: SocialDraft) -> Bool {
        guard let challenge = draft.challenge else { return false }
        return challenge != SocialChallengeDraft()
    }

    private var value: SocialChallengeDraft { draft.challenge ?? SocialChallengeDraft() }

    private func update(_ change: (inout SocialChallengeDraft) -> Void) {
        var new = value
        change(&new)
        draft.challenge = new
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            disciplineSection
            formatSection
            startSection
            durationSection
            descriptionSection
            summary
        }
        .tint(Theme.challenge)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: value)
        .sensoryFeedback(.selection, trigger: value.discipline)
        .sensoryFeedback(.selection, trigger: value.effectiveFormat)
        .sensoryFeedback(.selection, trigger: value.days)
        .sensoryFeedback(.selection, trigger: value.startsAt == nil)
        .sensoryFeedback(.selection, trigger: value.goal)
        .onChange(of: action) { _, new in handle(new) }
        .onAppear {
            handle(action)
            prepare()
        }
        .onDisappear {
            if draft.challenge == SocialChallengeDraft() { draft.challenge = nil }
        }
    }

    /// Prázdný draft dostane výchozí výzvu (aby šla odeslat bez dotyku), chybějící cíl se doplní.
    private func prepare() {
        if draft.challenge == nil { draft.challenge = SocialChallengeDraft() }
        if value.effectiveFormat == .goal, value.goal == nil {
            update { $0.goal = SocialChallengeDraft.defaultGoal($0.discipline) }
        }
        if let date = value.startsAt { lastDate = date }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        _ = action
    }

    // MARK: Disciplína

    private var disciplineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialChallengeFormCopy.discipline, icon: "list.bullet")
            // Pevná mřížka (ne líná), ať ScrollView dostane jistou výšku.
            let all = Array(SocialChallenge.Discipline.allCases)
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: all.count, by: 2)), id: \.self) { start in
                    GridRow {
                        disciplineTile(all[start])
                        if start + 1 < all.count { disciplineTile(all[start + 1]) } else { Color.clear.frame(height: 0) }
                    }
                }
            }
        }
    }

    private func disciplineTile(_ discipline: SocialChallenge.Discipline) -> some View {
        let selected = value.discipline == discipline
        return Button { select(discipline) } label: {
            HStack(spacing: 8) {
                Image(systemName: discipline.symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(selected ? Theme.challenge : .white.opacity(0.6))
                    .frame(width: 22)
                Text(discipline.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(selected ? 1 : 0.8))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(selected ? Theme.challenge.opacity(0.16) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Theme.challenge : .clear, lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Nová disciplína: cíl se vrátí na její výchozí hodnotu a formát je ten, který u ní autor zvolil, jinak výchozí.
    private func select(_ discipline: SocialChallenge.Discipline) {
        guard discipline != value.discipline else { return }
        update {
            $0.discipline = discipline
            $0.format = pickedFormats[discipline]
            $0.goal = $0.effectiveFormat == .goal ? SocialChallengeDraft.defaultGoal(discipline) : nil
        }
    }

    // MARK: Formát a cíl

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialChallengeFormCopy.format, icon: "flag.checkered")
            segments(
                SocialChallenge.Format.allCases.map { ($0, $0.title) },
                selected: value.effectiveFormat
            ) { format in
                pickedFormats[value.discipline] = format
                update {
                    $0.format = format
                    if format == .goal {
                        let range = $0.discipline.goalRange
                        if let goal = $0.goal, range.contains(goal) {} else { $0.goal = SocialChallengeDraft.defaultGoal($0.discipline) }
                    }
                }
            }
            if value.effectiveFormat == .goal {
                goalStepper
                    .transition(.opacity)
            }
        }
    }

    private var goalStepper: some View {
        let discipline = value.discipline
        let range = discipline.goalRange
        let binding = Binding<Double>(
            get: { min(max(value.goal ?? SocialChallengeDraft.defaultGoal(discipline), range.lowerBound), range.upperBound) },
            set: { new in update { $0.goal = new } }
        )
        let shown = binding.wrappedValue
        let number = discipline == .average
            ? shown.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "cs_CZ")))
            : Int(shown).formatted()
        let unit = discipline.unit
        return VStack(alignment: .leading, spacing: 6) {
            Stepper(value: binding, in: range, step: SocialChallengeDraft.goalStep(discipline)) {
                HStack(spacing: 6) {
                    Text(SocialChallengeFormCopy.goal)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(discipline == .legDarts ? "nejvýš \(number) \(unit)" : "\(number)\(unit.isEmpty ? "" : " \(unit)")")
                        .font(.system(size: 17, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .colorScheme(.dark)
            Text(SocialChallengeFormCopy.goalHint(discipline))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
    }

    // MARK: Začátek

    private var startSection: some View {
        let now = Date.now
        let limit = now.addingTimeInterval(Double(SocialChallengeDraft.maxStartDays) * 86_400)
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialChallengeFormCopy.start, icon: "calendar")
            segments(
                [(true, SocialChallengeFormCopy.now), (false, SocialChallengeFormCopy.date)],
                selected: value.startsAt == nil
            ) { immediate in
                if immediate {
                    if let date = value.startsAt { lastDate = date }
                    update { $0.startsAt = nil }
                } else {
                    // Výchozí datum je za hodinu, ať je v rozsahu i po chvíli váhání.
                    let date = lastDate.map { max($0, now.addingTimeInterval(60)) } ?? now.addingTimeInterval(3600)
                    update { $0.startsAt = min(date, limit) }
                }
            }
            if value.startsAt != nil {
                DatePicker(
                    SocialChallengeFormCopy.start,
                    selection: Binding(
                        get: { value.startsAt ?? now },
                        set: { new in
                            lastDate = new
                            update { $0.startsAt = new }
                        }
                    ),
                    in: now...limit,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "cs_CZ"))
                .colorScheme(.dark)
                .tint(Theme.challenge)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .transition(.opacity)
            }
        }
    }

    // MARK: Délka

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialChallengeFormCopy.duration, icon: "clock.fill")
            segments(
                SocialChallengeDraft.days.map { ($0, SocialChallengeFormCopy.days($0)) },
                selected: value.days
            ) { days in update { $0.days = days } }
        }
    }

    // MARK: Popis

    private var descriptionSection: some View {
        let limit = SocialChallengeDraft.descriptionLimit
        let binding = Binding<String>(
            get: { value.description },
            set: { new in update { $0.description = String(new.prefix(limit)) } }
        )
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle(SocialChallengeFormCopy.description, icon: "text.alignleft")
                Spacer()
                Text("\(value.description.count)/\(limit)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(value.description.count >= limit ? Theme.warning : .white.opacity(0.4))
            }
            TextField(SocialChallengeFormCopy.description, text: binding, axis: .vertical)
                .lineLimit(2...6)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .padding(12)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: Souhrn

    private var summary: some View {
        let now = Date.now
        let start = value.startsAt.map { $0.formatted(Self.dateStyle) } ?? SocialChallengeFormCopy.now.lowercased()
        let end = value.endDate(now: now).formatted(Self.dateStyle)
        return Label(SocialChallengeFormCopy.summary(from: start, to: end), systemImage: "calendar.badge.clock")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.challenge)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static let dateStyle = Date.FormatStyle(date: .abbreviated, time: .shortened, locale: Locale(identifier: "cs_CZ"))

    // MARK: Společné

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
    }

    /// Kapsle s výběrem jedné hodnoty, stejný styl jako délka hlasování.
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
                            if isSelected { Capsule().fill(Theme.challenge) }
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

#Preview("Formulář výzvy") {
    @Previewable @State var draft = SocialDraft(kind: .challenge, body: "Týdenní výzva")
    @Previewable @State var action: SocialComposerAction?
    ScrollView {
        VStack(spacing: 20) {
            SocialChallengeForm(draft: $draft, action: $action)
            SocialChallengeCard(
                post: {
                    var post = SocialPost(id: "p", cursor: 0, kind: .challenge, body: draft.body, createdAt: SocialDate.iso(.now),
                                          author: SocialAuthor(publicId: "u", username: "michal", first: "Michal", last: "H.", photo: nil),
                                          mine: true, hidden: false, likes: 0, comments: 0, liked: false)
                    post.challenge = (draft.challenge ?? SocialChallengeDraft()).previewChallenge()
                    return post
                }(),
                challenge: (draft.challenge ?? SocialChallengeDraft()).previewChallenge(),
                onJoin: { true }, onShowBoard: {}
            )
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}

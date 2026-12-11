import SwiftUI

/// Texty formuláře kvízu na jednom místě.
enum SocialQuizFormCopy {
    static let composerTitle = "Nový kvíz"
    static let placeholder = "Na co se zeptáš?"
    static let questionLabel = "Otázka kvízu"
    static let answers = "Odpovědi"
    static let answersHint = "Klepnutím na kolečko označ správnou."
    static let answer = "Odpověď"
    static let nextAnswer = "Další odpověď"
    static let addAnswer = "Přidat odpověď"
    static let removeAnswer = "Odebrat odpověď"
    static let markCorrect = "Označit jako správnou"
    static let correct = "Správná odpověď"
    static let duplicate = "Dvě odpovědi jsou stejné."
    static let missingCorrect = "Označ správnou odpověď."
    static let explanation = "Vysvětlení (volitelné)"
    static let duration = "Délka"
    static let noEnd = "Bez konce"
    static let dockTitle = "Kvíz"
    static let icon = "questionmark.bubble.fill"
}

/// Formulář druhu Kvíz: otázka je text v kostře, pod ní 2–4 odpovědi (kolečkem se
/// označí právě jedna správná), volitelné vysvětlení a délka (výchozí bez konce).
/// `draft.quiz` vznikne až první úpravou formuláře, prázdný composer jde zavřít bez dotazu.
struct SocialQuizForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focus: Field?
    @Namespace private var durationSlider
    /// Zvýší se při každém označení správné odpovědi (haptika).
    @State private var marks = 0

    /// Otázka kvízu má nejvýš 300 znaků (kostra podle toho hlídá text).
    static let questionLimit = 300

    private enum Field: Hashable {
        case option(Int)
        case explanation
    }

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .quiz, icon: SocialQuizFormCopy.icon, title: SocialQuizFormCopy.dockTitle) { $0.quiz != nil }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        !draft.trimmedBody.isEmpty && draft.quiz?.isValid == true
    }

    static func placeholder(_ draft: SocialDraft) -> String { SocialQuizFormCopy.placeholder }

    static func hasContent(_ draft: SocialDraft) -> Bool { draft.quiz != nil }

    /// Kvíz z draftu; první změna ho do draftu zapíše.
    private var quiz: SocialQuizDraft { draft.quiz ?? SocialQuizDraft() }

    private func update(_ change: (inout SocialQuizDraft) -> Void) {
        var value = quiz
        change(&value)
        draft.quiz = value
    }

    private static func clean(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            answersSection
            explanationField
            durationSection
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: quiz.options.count)
        .sensoryFeedback(.selection, trigger: marks)
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
    }

    /// Tlačítko Kvíz v doku skočí na první prázdnou odpověď (nebo ji přidá).
    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        guard action == .quiz else { return }
        if let empty = quiz.options.firstIndex(where: { Self.clean($0).isEmpty }) {
            focus = .option(empty)
        } else if quiz.options.count < SocialQuizDraft.maxOptions {
            addOption()
        } else {
            focus = .option(0)
        }
    }

    // MARK: Odpovědi

    private var answersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                sectionTitle(SocialQuizFormCopy.answers, icon: "list.bullet")
                Text(SocialQuizFormCopy.answersHint)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
            VStack(spacing: 8) {
                ForEach(quiz.options.indices, id: \.self) { index in
                    optionRow(index)
                        .transition(reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                }
                if quiz.options.count < SocialQuizDraft.maxOptions {
                    addOptionRow
                }
            }
            if let hint = answersHint {
                Label(hint, systemImage: "info.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.orange)
                    .transition(.opacity)
            }
        }
    }

    private var answersHint: String? {
        let list = quiz.filled.map { $0.lowercased() }
        if Set(list).count != list.count { return SocialQuizFormCopy.duplicate }
        if draft.quiz != nil, list.count >= 2, quiz.filledCorrect == nil { return SocialQuizFormCopy.missingCorrect }
        return nil
    }

    private func optionRow(_ index: Int) -> some View {
        let options = quiz.options
        let focused = focus == .option(index)
        let value = Self.clean(options[index])
        let duplicate = !value.isEmpty && options.indices.contains { $0 < index && Self.clean(options[$0]).lowercased() == value.lowercased() }
        let correct = quiz.correct == index
        return HStack(spacing: 12) {
            Button {
                update { $0.correct = index }
                marks += 1
            } label: {
                Image(systemName: correct ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(correct ? Theme.positive : .white.opacity(0.35))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 30, height: 30)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(correct ? SocialQuizFormCopy.correct : SocialQuizFormCopy.markCorrect)
            .accessibilityAddTraits(correct ? .isSelected : [])
            TextField(index < 2 ? SocialQuizFormCopy.answer : SocialQuizFormCopy.nextAnswer, text: Binding(
                get: { quiz.options.indices.contains(index) ? quiz.options[index] : "" },
                set: { text in
                    guard quiz.options.indices.contains(index) else { return }
                    let trimmed = String(text.replacingOccurrences(of: "\n", with: " ").prefix(SocialPollDraft.optionLimit))
                    guard trimmed != quiz.options[index] else { return }
                    update { $0.options[index] = trimmed }
                }
            ))
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .focused($focus, equals: .option(index))
            .submitLabel(index + 1 < options.count ? .next : .done)
            .onSubmit { focus = index + 1 < quiz.options.count ? .option(index + 1) : nil }
            if focused && value.count > SocialPollDraft.optionLimit - 20 {
                Text("\(SocialPollDraft.optionLimit - value.count)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.orange)
            }
            if duplicate {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .accessibilityLabel(SocialQuizFormCopy.duplicate)
            }
            if options.count > 2 {
                Button(SocialQuizFormCopy.removeAnswer, systemImage: "xmark") { removeOption(index) }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 26, height: 26)
                    .background(.white.opacity(0.08), in: Circle())
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 12)
        .frame(height: 54)
        .background(fieldBackground(focused: focused, warning: duplicate, correct: correct))
        .contentShape(Rectangle())
        .onTapGesture { focus = .option(index) }
        .animation(.easeOut(duration: 0.15), value: focused)
        .animation(.easeOut(duration: 0.15), value: correct)
    }

    private var addOptionRow: some View {
        Button(action: addOption) {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Theme.quiz)
                    .frame(width: 30, height: 30)
                Text(SocialQuizFormCopy.addAnswer)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.quiz)
                Spacer()
                Text("ještě \(SocialQuizDraft.maxOptions - quiz.options.count)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.leading, 8)
            .padding(.trailing, 14)
            .frame(height: 54)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.quiz.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
    }

    private func addOption() {
        guard quiz.options.count < SocialQuizDraft.maxOptions else { return }
        update { $0.options.append("") }
        focus = .option(quiz.options.count - 1)
    }

    /// Odebere odpověď; označená správná se posune s ostatními (odebraná správná se zruší).
    private func removeOption(_ index: Int) {
        guard quiz.options.indices.contains(index), quiz.options.count > 2 else { return }
        if case .option(let current) = focus, current >= index { focus = nil }
        update { quiz in
            quiz.options.remove(at: index)
            if let correct = quiz.correct {
                if correct == index { quiz.correct = nil } else if correct > index { quiz.correct = correct - 1 }
            }
        }
    }

    // MARK: Vysvětlení

    private var explanationField: some View {
        let count = Self.clean(quiz.explanation).count
        let focused = focus == .explanation
        return VStack(alignment: .trailing, spacing: 6) {
            TextField(SocialQuizFormCopy.explanation, text: Binding(
                get: { quiz.explanation },
                set: { text in
                    guard text != quiz.explanation else { return }
                    update { $0.explanation = text }
                }
            ), axis: .vertical)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(.white)
            .lineLimit(1...5)
            .focused($focus, equals: .explanation)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(fieldBackground(focused: focused, warning: count > SocialQuizDraft.explanationLimit))
            .animation(.easeOut(duration: 0.15), value: focused)
            Text("\(count)/\(SocialQuizDraft.explanationLimit)")
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(count > SocialQuizDraft.explanationLimit ? .red : .white.opacity(0.35))
        }
    }

    // MARK: Délka

    /// Volby délky: nejdřív „Bez konce“ (nil), pak hodnoty ankety.
    private static let durations: [(hours: Int?, title: String)] =
        [(nil, SocialQuizFormCopy.noEnd)] + SocialPollDraft.durations.map { (Optional($0.hours), $0.title) }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SocialQuizFormCopy.duration, icon: "clock.fill")
            HStack(spacing: 0) {
                ForEach(Self.durations, id: \.title) { duration in
                    let selected = quiz.hours == duration.hours
                    Button {
                        update { $0.hours = duration.hours }
                    } label: {
                        Text(duration.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(selected ? .black : .white.opacity(0.75))
                            .fixedSize()
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background {
                                if selected {
                                    Capsule()
                                        .fill(SocialPollStyle.fill)
                                        .matchedGeometryEffect(id: "duration", in: durationSlider)
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(3)
            .background(.white.opacity(0.06), in: Capsule())
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: quiz.hours)
            .sensoryFeedback(.selection, trigger: quiz.hours)
        }
    }

    // MARK: Drobnosti

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
    }

    private func fieldBackground(focused: Bool, warning: Bool = false, correct: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let stroke: Color = warning ? .orange : correct ? Theme.positive.opacity(0.7) : focused ? Theme.quiz : .white.opacity(0.10)
        return shape
            .fill(correct ? Theme.positive.opacity(0.08) : focused ? Theme.quiz.opacity(0.10) : .white.opacity(0.05))
            .overlay { shape.strokeBorder(stroke, lineWidth: focused || warning || correct ? 1.5 : 1) }
    }
}

extension SocialQuizDraft {
    /// Kvíz z formuláře jako hlasování pro kartu (náhled a čerstvě přidaný příspěvek): vyplněné
    /// odpovědi s dočasnými id od 1, správná odpověď a vysvětlení, výsledky viditelné jako u autora.
    var previewPoll: SocialPoll {
        let options = filled.enumerated().map { SocialPoll.Option(id: $0.offset + 1, label: $0.element, votes: 0) }
        let closesAt = hours.map { ISO8601DateFormatter().string(from: Date.now.addingTimeInterval(Double($0) * 3600)) }
        let explanation = explanation.trimmingCharacters(in: .whitespacesAndNewlines)
        return SocialPoll(
            options: options, voters: 0, myVotes: [], multiple: false, anonymous: false, changeable: false,
            closesAt: closesAt, closed: false, mode: .quiz,
            correctOptionId: filledCorrect.map { $0 + 1 },
            explanation: explanation.isEmpty ? nil : explanation,
            resultsHidden: false
        )
    }
}

#Preview("Formulář kvízu") {
    @Previewable @State var draft: SocialDraft = {
        var draft = SocialDraft(kind: .quiz, body: "Kolik je nejvyšší nához třemi šipkami?")
        draft.quiz = SocialQuizDraft(options: ["60", "170", "180"], correct: 2, explanation: "Tři trojité dvacítky.", hours: nil)
        return draft
    }()
    @Previewable @State var action: SocialComposerAction?
    ScrollView {
        VStack(alignment: .leading, spacing: 20) {
            SocialQuizForm(draft: $draft, action: $action)
            if let quiz = draft.quiz {
                SocialQuizCard(poll: quiz.previewPoll, isMine: true, onVote: { _ in })
            }
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}

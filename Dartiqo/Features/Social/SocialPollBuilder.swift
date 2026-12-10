import SwiftUI

/// Nová anketa krok za krokem: 1. otázka, 2. odpovědi, 3. pravidla.
/// Nahoře živý náhled karty, dole Zpět a Pokračovat. Hotová anketa se vloží do příspěvku.
struct SocialPollBuilder: View {
    var onDone: (String, SocialPollDraft) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Step: Int, CaseIterable {
        case question, answers, rules

        var title: String {
            switch self {
            case .question: "Otázka"
            case .answers: "Odpovědi"
            case .rules: "Pravidla"
            }
        }
    }

    private enum Field: Hashable {
        case question
        case option(Int)
    }

    @State private var step: Step = .question
    /// Kterým směrem se kroky posouvají (kvůli animaci).
    @State private var forward = true
    @State private var question: String
    @State private var poll: SocialPollDraft
    @FocusState private var focus: Field?
    @Namespace private var durationSlider

    private static let questionLimit = 300
    private static let suggestions = ["Jaký double máte nejradši?", "Kolik hodin týdně trénujete?", "Šipky z wolframu, nebo mosazi?", "Kde hrajete nejčastěji?"]

    init(question: String, draft: SocialPollDraft, onDone: @escaping (String, SocialPollDraft) -> Void) {
        self.onDone = onDone
        _question = State(initialValue: question)
        _poll = State(initialValue: draft)
    }

    private var typingAnswer: Bool {
        if case .option = focus { return true }
        return false
    }

    private var trimmedQuestion: String { question.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canContinue: Bool {
        switch step {
        case .question: !trimmedQuestion.isEmpty && trimmedQuestion.count <= Self.questionLimit
        case .answers: poll.isValid
        case .rules: true
        }
    }

    var body: some View {
        NavigationStack {
          ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    SocialPollDraftPreview(question: trimmedQuestion, draft: poll, highlight: step.rawValue)
                        .padding(.top, 4)
                    stepper
                    Group {
                        switch step {
                        case .question: questionStep
                        case .answers: answersStep
                        case .rules: rulesStep
                        }
                    }
                    .id(step)
                    .transition(stepTransition)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, typingAnswer ? 280 : 24)
            }
            .scrollDismissesKeyboard(.interactively)
            // Pole, do kterého se píše, odjede nad klávesnici a spodní lištu.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                guard let field = focus else { return }
                withAnimation(.smooth) { proxy.scrollTo(field, anchor: .center) }
            }
            .onChange(of: focus) { _, field in
                guard let field else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    withAnimation(.smooth) { proxy.scrollTo(field, anchor: .center) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Při psaní odpovědí by lišta nad klávesnicí zakryla další pole.
                if !typingAnswer { bottomBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
            }
            .animation(.snappy, value: typingAnswer)
            .background { backdrop }
            .navigationTitle("Nová anketa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
          }
        }
        .preferredColorScheme(.dark)
        // Rozepsanou anketu nejde omylem stáhnout dolů, jen přes Zavřít.
        .interactiveDismissDisabled(!trimmedQuestion.isEmpty || !poll.filled.isEmpty)
        .tint(Theme.brand)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86), value: step)
        .animation(.spring(response: 0.38, dampingFraction: 0.85), value: poll.options.count)
        .sensoryFeedback(.selection, trigger: step)
        .onAppear { focus = trimmedQuestion.isEmpty ? .question : nil }
    }

    private var stepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    // MARK: Kroky nahoře

    /// Tři kroky jako kapsle. Hotový krok jde klepnutím otevřít znovu.
    /// Tři kroky jako tři šipky jednoho náhozu. Hotový krok jde klepnutím otevřít znovu.
    private var stepper: some View {
        HStack(spacing: 0) {
            ForEach(Step.allCases, id: \.self) { item in
                let current = item == step
                let done = item.rawValue < step.rawValue
                if item != .question {
                    Capsule()
                        .fill(item.rawValue <= step.rawValue ? AnyShapeStyle(DartBoard.green) : AnyShapeStyle(.white.opacity(0.12)))
                        .frame(height: 2)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 8)
                }
                Button {
                    go(to: item)
                } label: {
                    HStack(spacing: 7) {
                        ZStack {
                            Circle()
                                .fill(done ? DartBoard.green : (current ? DartBoard.red : Color.white.opacity(0.06)))
                            Circle()
                                .strokeBorder(current ? DartBoard.cream.opacity(0.9) : .white.opacity(done ? 0 : 0.15), lineWidth: 1.5)
                            if done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundStyle(.white)
                            } else {
                                Text("\(item.rawValue + 1)")
                                    .font(.system(size: 12, weight: .heavy).monospacedDigit())
                                    .foregroundStyle(current ? .white : .white.opacity(0.4))
                            }
                        }
                        .frame(width: 26, height: 26)
                        Text(item.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(current ? .white : (done ? DartBoard.green : .white.opacity(0.4)))
                    }
                    .fixedSize()
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!done)
                .accessibilityLabel("Krok \(item.rawValue + 1): \(item.title)")
                .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
        .animation(.snappy, value: step)
    }

    private func go(to target: Step) {
        guard target != step else { return }
        forward = target.rawValue > step.rawValue
        step = target
        switch target {
        case .question: focus = .question
        case .answers: focus = poll.filled.count < 2 ? .option(poll.options.firstIndex { $0.trimmingCharacters(in: .whitespaces).isEmpty } ?? 0) : nil
        case .rules: focus = nil
        }
    }

    // MARK: 1. Otázka

    private var questionStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Na co se chceš zeptat?", detail: "Otázka bude text příspěvku.")
            TextField("Třeba: Jaký double máte nejradši?", text: $question, axis: .vertical)
                .font(.system(size: 22, weight: .semibold))
                .lineLimit(2...5)
                .foregroundStyle(.white)
                .focused($focus, equals: .question)
                .submitLabel(.next)
                .onChange(of: question) { _, value in
                    // Enter otázku nezalomí, ale posune na odpovědi.
                    if value.contains("\n") {
                        question = value.replacingOccurrences(of: "\n", with: "")
                        if canContinue { go(to: .answers) }
                    }
                }
                .padding(16)
                .background(fieldBackground(focused: focus == .question))
                .id(Field.question)
            HStack {
                Spacer()
                Text("\(trimmedQuestion.count)/\(Self.questionLimit)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(trimmedQuestion.count > Self.questionLimit ? .red : .white.opacity(0.35))
            }
            if trimmedQuestion.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Inspirace")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.5))
                    FlowChips(items: Self.suggestions) { suggestion in
                        question = suggestion
                    }
                }
                .transition(.opacity)
            }
        }
    }

    // MARK: 2. Odpovědi

    private var answersStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Jaké jsou možnosti?", detail: "Aspoň 2, nejvýš \(SocialPollDraft.maxOptions) odpovědí.")
            VStack(spacing: 8) {
                ForEach(poll.options.indices, id: \.self) { index in
                    optionField(index)
                        .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                }
                if poll.options.count < SocialPollDraft.maxOptions {
                    addOptionRow
                }
            }
            if let hint = answersHint {
                Label(hint, systemImage: "info.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.orange)
            }
        }
    }

    private var answersHint: String? {
        let list = poll.filled.map { $0.lowercased() }
        if Set(list).count != list.count { return "Dvě odpovědi jsou stejné." }
        return nil
    }

    private func optionField(_ index: Int) -> some View {
        let focused = focus == .option(index)
        let value = poll.options[index].trimmingCharacters(in: .whitespacesAndNewlines)
        let duplicate = !value.isEmpty && poll.options.indices.contains { $0 < index && poll.options[$0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == value.lowercased() }
        let filled = !value.isEmpty
        return HStack(spacing: 12) {
            SocialPollTarget(index: index, hit: filled, lit: focused || filled, square: poll.multiple, size: 30)
            TextField(index < 2 ? "Odpověď" : "Další odpověď", text: Binding(
                get: { poll.options.indices.contains(index) ? poll.options[index] : "" },
                set: { value in
                    guard poll.options.indices.contains(index) else { return }
                    poll.options[index] = String(value.replacingOccurrences(of: "\n", with: " ").prefix(SocialPollDraft.optionLimit))
                }
            ))
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .focused($focus, equals: .option(index))
            .submitLabel(index + 1 < poll.options.count ? .next : .done)
            .onSubmit {
                focus = index + 1 < poll.options.count ? .option(index + 1) : nil
            }
            if focused && value.count > SocialPollDraft.optionLimit - 20 {
                Text("\(SocialPollDraft.optionLimit - value.count)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.orange)
            }
            if duplicate {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .accessibilityLabel("Stejná odpověď už je v anketě")
            }
            if poll.options.count > 2 {
                Button("Odebrat odpověď", systemImage: "xmark") {
                    poll.options.remove(at: index)
                    if case .option(let current) = focus, current >= poll.options.count { focus = nil }
                }
                .labelStyle(.iconOnly)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 26, height: 26)
                .background(.white.opacity(0.08), in: Circle())
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .frame(height: 56)
        .background(fieldBackground(focused: focused, warning: duplicate, tint: DartBoard.color(index)))
        .contentShape(Rectangle())
        .onTapGesture { focus = .option(index) }
        .id(Field.option(index))
        .animation(.easeOut(duration: 0.15), value: focused)
    }

    private var addOptionRow: some View {
        Button {
            poll.options.append("")
            focus = .option(poll.options.count - 1)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(DartBoard.color(poll.options.count))
                    .frame(width: 30, height: 30)
                    .overlay {
                        RoundedRectangle(cornerRadius: poll.multiple ? 8 : 15, style: .continuous)
                            .strokeBorder(DartBoard.color(poll.options.count).opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    }
                Text("Přidat odpověď")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                Spacer()
                Text("ještě \(SocialPollDraft.maxOptions - poll.options.count)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.leading, 10)
            .padding(.trailing, 14)
            .frame(height: 56)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.brand.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
    }

    // MARK: 3. Pravidla

    private var rulesStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepTitle("Jak se bude hlasovat?", detail: "Délku a pravidla po přidání už nejde změnit.")
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    sectionTitle("Délka hlasování", icon: "clock.fill")
                    Spacer()
                    Text("skončí " + Date.now.addingTimeInterval(Double(poll.hours) * 3600).formatted(.dateTime.weekday(.abbreviated).day().month(.defaultDigits).hour().minute()))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                durationPicker
            }
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("Pravidla", icon: "slider.horizontal.3")
                HStack(spacing: 8) {
                    ruleTile("Více odpovědí", icon: "checklist", isOn: $poll.multiple)
                    ruleTile("Anonymní", icon: "eye.slash.fill", isOn: $poll.anonymous)
                    ruleTile("Změna hlasu", icon: "arrow.triangle.2.circlepath", isOn: $poll.changeable)
                }
                Text(rulesSummary)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                    .animation(.easeOut(duration: 0.2), value: rulesSummary)
            }
        }
    }

    private var durationPicker: some View {
        HStack(spacing: 0) {
            ForEach(SocialPollDraft.durations, id: \.hours) { duration in
                let selected = poll.hours == duration.hours
                Button {
                    poll.hours = duration.hours
                } label: {
                    Text(duration.title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(selected ? .black : .white.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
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
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: poll.hours)
        .sensoryFeedback(.selection, trigger: poll.hours)
    }

    private func ruleTile(_ title: String, icon: String, isOn: Binding<Bool>) -> some View {
        let on = isOn.wrappedValue
        return Button {
            isOn.wrappedValue.toggle()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(on ? .black : Theme.brand)
                    .frame(width: 40, height: 40)
                    .background {
                        Circle().fill(on ? AnyShapeStyle(SocialPollStyle.fill) : AnyShapeStyle(Theme.brand.opacity(0.12)))
                    }
                    .symbolEffect(.bounce, value: on)
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(on ? 1 : 0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(on ? "Zapnuto" : "Vypnuto")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(on ? Theme.brand : .white.opacity(0.35))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(on ? Theme.brand.opacity(0.10) : .white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(on ? Theme.brand.opacity(0.7) : .white.opacity(0.08), lineWidth: on ? 1.5 : 1)
            }
        }
        .buttonStyle(SocialTileStyle())
        .animation(.snappy, value: on)
        .sensoryFeedback(.selection, trigger: on)
        .accessibilityLabel(title)
        .accessibilityValue(on ? "zapnuto" : "vypnuto")
        .accessibilityAddTraits(.isToggle)
    }

    private var rulesSummary: String {
        [
            poll.multiple ? "Jde vybrat víc odpovědí" : "Jen jedna odpověď",
            poll.anonymous ? "nikdo neuvidí, kdo jak hlasoval" : "u hlasů bude vidět, kdo hlasoval",
            poll.changeable ? "hlas jde do konce změnit" : "hlas už nejde změnit"
        ].joined(separator: " · ") + "."
    }

    // MARK: Spodní lišta

    private var bottomBar: some View {
        HStack(spacing: 10) {
            if step != .question {
                Button {
                    go(to: Step(rawValue: step.rawValue - 1) ?? .question)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .glassEffect(.regular.interactive(), in: .circle)
                }
                .accessibilityLabel("Zpět")
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
            Button {
                if step == .rules {
                    onDone(trimmedQuestion, poll)
                    dismiss()
                } else {
                    go(to: Step(rawValue: step.rawValue + 1) ?? .rules)
                }
            } label: {
                HStack(spacing: 8) {
                    Text(step == .rules ? "Vložit anketu" : "Pokračovat")
                    Image(systemName: step == .rules ? "checkmark" : "arrow.right")
                }
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(canContinue ? .black : .white.opacity(0.4))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background {
                    Capsule().fill(canContinue ? AnyShapeStyle(SocialPollStyle.fill) : AnyShapeStyle(.white.opacity(0.08)))
                }
                .shadow(color: Theme.brand.opacity(canContinue ? 0.3 : 0), radius: 14, y: 4)
            }
            .buttonStyle(SocialTileStyle())
            .disabled(!canContinue)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .animation(.snappy, value: canContinue)
        .animation(.snappy, value: step)
    }

    // MARK: Drobnosti

    private func stepTitle(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 24, weight: .black).width(.expanded))
                .kerning(-0.6)
                .foregroundStyle(.white)
            Text(detail)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
    }

    private func fieldBackground(focused: Bool, warning: Bool = false, tint: Color = Theme.brand) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return shape
            .fill(focused ? tint.opacity(0.10) : .white.opacity(0.05))
            .overlay {
                shape.strokeBorder(warning ? .orange : (focused ? tint : .white.opacity(0.10)), lineWidth: focused || warning ? 1.5 : 1)
            }
    }

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color(white: 0.04)
            RadialGradient(colors: [DartBoard.red.opacity(0.20), .clear], center: UnitPoint(x: 0.25, y: 0), startRadius: 0, endRadius: 360)
                .frame(height: 380)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: - Sdílené kousky ankety

enum SocialPollStyle {
    /// Žlutá do oranžové, stejná jako u ankety ve feedu.
    static let fill = LinearGradient(colors: [Theme.brand, Color(red: 1, green: 0.66, blue: 0.1)], startPoint: .leading, endPoint: .trailing)
}

/// Náhled ankety, jak bude vypadat ve feedu (před hlasováním). Terč ukazuje
/// odpovědi jako stejně velké výseče v jejich barvách.
struct SocialPollDraftPreview: View {
    /// nil = otázku neukazovat (v příspěvku je nad náhledem jako text).
    var question: String?
    var draft: SocialPollDraft
    /// Který krok editoru je otevřený (0 otázka, 1 odpovědi, 2 pravidla); ostatní části náhledu ztlumí.
    var highlight: Int? = nil

    private var duration: String {
        SocialPollDraft.durations.first { $0.hours == draft.hours }?.title ?? "\(draft.hours) h"
    }

    private func dim(_ part: Int) -> Double { highlight == nil || highlight == part ? 1 : 0.6 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let question {
                Text(question.isEmpty ? "Tvoje otázka" : question)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(question.isEmpty ? .white.opacity(0.3) : .white)
                    .lineLimit(3)
                    .padding(.horizontal, 4)
                    .opacity(dim(0))
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Label("Anketa", systemImage: "target")
                        .font(.system(size: 11, weight: .heavy))
                        .kerning(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(DartBoard.cream)
                    Spacer(minLength: 6)
                    HStack(spacing: 6) {
                        Circle().fill(Color(red: 0.3, green: 0.9, blue: 0.45)).frame(width: 6, height: 6)
                        Text(duration)
                            .contentTransition(.numericText())
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(.white.opacity(0.08), in: Capsule())
                    .opacity(dim(2))
                }
                HStack(spacing: 14) {
                    SocialPollBoard(
                        shares: Array(repeating: 1 / Double(draft.options.count), count: draft.options.count),
                        numbers: false
                    )
                    .frame(width: 84, height: 84)
                    .opacity(dim(1))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("0")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("hlasujících")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(.top, -6)
                        HStack(spacing: 8) {
                            meta(draft.multiple ? "Více odpovědí" : "1 odpověď", icon: draft.multiple ? "checklist" : "scope")
                            if draft.anonymous { meta("Anonymní", icon: "eye.slash.fill") }
                            if !draft.changeable { meta("Bez změny", icon: "lock.fill") }
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.top, 4)
                        .opacity(dim(2))
                    }
                    Spacer(minLength: 0)
                }
                VStack(spacing: 6) {
                    ForEach(Array(draft.options.enumerated()), id: \.offset) { index, option in
                        let label = option.trimmingCharacters(in: .whitespacesAndNewlines)
                        HStack(spacing: 10) {
                            SocialPollTarget(index: index, lit: !label.isEmpty, square: draft.multiple, size: 22)
                            Text(label.isEmpty ? "Odpověď \(index + 1)" : label)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(label.isEmpty ? .white.opacity(0.3) : .white)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 9)
                        .frame(height: 38)
                        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .opacity(dim(1))
            }
            .padding(12)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(white: 0.06))
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(RadialGradient(colors: [DartBoard.red.opacity(0.14), .clear], center: UnitPoint(x: 0.15, y: 0.3), startRadius: 0, endRadius: 180))
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(.white.opacity(0.09), lineWidth: 1)
            }
        }
        .animation(.snappy, value: draft)
        .animation(.easeOut(duration: 0.2), value: highlight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Náhled ankety")
    }

    private func meta(_ title: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold))
            Text(title)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(.white.opacity(0.5))
    }
}

/// Kapsle s návrhy, zalomené do řádků.
private struct FlowChips: View {
    var items: [String]
    var onPick: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                Button(item) { onPick(item) }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(.white.opacity(0.07), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
                    .buttonStyle(SocialTileStyle())
            }
        }
    }
}

/// Jednoduché zalamování prvků do řádků.
private struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                y += row + spacing
                x = 0
                row = 0
            }
            x += size.width + spacing
            row = max(row, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, width), height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                y += row + spacing
                x = bounds.minX
                row = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}

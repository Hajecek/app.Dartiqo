import SwiftUI

/// V jakém stavu je kvíz pro toho, kdo se dívá.
enum QuizState: Equatable {
    /// Ještě neodpověděl: odpovědi jsou dlaždice, klepnutí hned hlasuje.
    case answering
    /// Klepl, server ještě neodpověděl. Žádný verdikt ani výsledky.
    case pending
    /// Odpověděl (nebo kvíz skončil): správná odpověď, moje odpověď a rozložení.
    case revealed(correct: Int, mine: Int?)
    /// Autor kvízu: vidí správnou odpověď a rozložení, nehlasuje.
    case authorView(correct: Int)
}

extension SocialPoll {
    /// Hlas odeslaný, ale server ještě nevrátil vyhodnocení. Optimistický `apply`
    /// u skrytých výsledků jen přičte hlasy, správnou odpověď nezná.
    /// Smlouva se serverem: odpověď na hlas v kvízu vždy odhalí (`resultsHidden false`
    /// a `correctOptionId`), takže „pending“ trvá jen do návratu hlasování, po chybě
    /// feed vrátí zálohu bez hlasu.
    var quizPending: Bool { voted && (resultsHidden || correctOptionId == nil) }

    /// Stav karty kvízu. `pending` dává karta z `quizPending`.
    func quizState(isMine: Bool, pending: Bool) -> QuizState {
        if isMine, let correct = correctOptionId { return .authorView(correct: correct) }
        if pending { return .pending }
        if let correct = correctOptionId, !resultsHidden { return .revealed(correct: correct, mine: myVotes.first) }
        return .answering
    }

    /// Kolik hlasujících odpovědělo správně (0…1); nil, dokud výsledky nejsou vidět.
    var communityCorrectShare: Double? {
        guard !resultsHidden, voters > 0, let correct = correctOptionId,
              let option = options.first(where: { $0.id == correct }) else { return nil }
        return Double(option.votes) / Double(voters)
    }
}

/// Texty kvízu na jednom místě.
enum SocialQuizCopy {
    static let title = "Kvíz"
    static let icon = "questionmark.circle.fill"
    static let over = "Ukončeno"
    static let pick = "Vyber odpověď"
    static let pending = "Vyhodnocuji…"
    static let correct = "správná odpověď"
    static let mine = "tvoje odpověď"
    static let wrong = "špatná odpověď"

    static func answers(_ n: Int) -> String {
        "\(n) " + (n == 1 ? "odpověď" : (2...4).contains(n) ? "odpovědi" : "odpovědí")
    }

    static func community(_ share: Double) -> String {
        "\(Int((share * 100).rounded())) % komunity odpovědělo správně"
    }

    static func author(_ voters: Int) -> String { "Tvůj kvíz · " + answers(voters) }
}

/// Kvíz v kartě příspěvku. Otázka je text příspěvku, tady jsou odpovědi:
/// klepnutí hned hlasuje, pak „Vyhodnocuji…“, a až server pošle správnou odpověď,
/// odhalí se zeleně (moje špatná červeně), vysvětlení a rozložení odpovědí.
struct SocialQuizCard: View {
    let poll: SocialPoll
    /// Vlastní kvíz: autor nehlasuje, jen vidí správnou odpověď a rozložení.
    let isMine: Bool
    let onVote: ([Int]) -> Void
    /// Pro seznam hlasujících (otevírá se z menu ⋯ v kartě).
    var postID: String = ""
    var showVoters: Binding<Bool> = .constant(false)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tapped = 0
    /// Hlas už je odeslaný: `onVote` volá server v Tasku a optimistický hlas přijde
    /// až potom, takže rychlé druhé klepnutí by poslalo druhý hlas.
    @State private var sent = false
    /// Pruhy rozložení vyrostou z nuly, až se ukážou.
    @State private var grown = false

    private var state: QuizState { poll.quizState(isMine: isMine, pending: poll.quizPending) }

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.selection, trigger: tapped)
        // Verdikt až z odpovědi serveru: správně .success, vedle .error.
        .sensoryFeedback(trigger: state) { old, new in
            guard old == .pending, case let .revealed(correct, mine) = new else { return nil }
            return mine == correct ? .success : .error
        }
        .sheet(isPresented: showVoters) {
            SocialPollVotersSheet(postID: postID, poll: poll)
                .presentationDetents([.medium, .large])
                .presentationBackground(.black)
        }
    }

    private func content(now: Date) -> some View {
        let over = poll.isOver(now)
        let state = state
        return VStack(alignment: .leading, spacing: 12) {
            header(status: over ? SocialQuizCopy.over : poll.closeDate.map { SocialPollView.remaining(until: $0, now: now) } ?? "")
            VStack(spacing: 8) {
                ForEach(Array(poll.options.enumerated()), id: \.element.id) { index, option in
                    switch state {
                    case .answering:
                        choiceTile(option, index: index, enabled: !isMine && !over && !sent)
                    case .pending:
                        pendingTile(option, index: index)
                    case let .revealed(correct, mine):
                        resultRow(option, correct: correct, mine: mine)
                    case let .authorView(correct):
                        resultRow(option, correct: correct, mine: nil)
                    }
                }
            }
            if showsResults(state), let explanation = poll.explanation, !explanation.isEmpty {
                explanationBox(explanation)
            }
            footer(state, over: over)
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: state)
        // Karta, která se do feedu vrací už odhalená, má pruhy hned plné.
        .onAppear { grown = showsResults(state) }
        .onChange(of: state) { old, new in
            guard showsResults(new) else { grown = false; return }
            // Růst pruhů jen při odhalení po vlastním hlasu.
            guard old == .pending, !reduceMotion else { grown = true; return }
            grown = false
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.05)) { grown = true }
        }
        // Po chybě feed vrátí zálohu bez hlasu: jde hlasovat znovu.
        .onChange(of: poll.myVotes) { _, votes in if votes.isEmpty { sent = false } }
    }

    private func showsResults(_ state: QuizState) -> Bool {
        switch state {
        case .revealed, .authorView: true
        case .answering, .pending: false
        }
    }

    private func header(status: String) -> some View {
        HStack {
            Label(SocialQuizCopy.title, systemImage: SocialQuizCopy.icon)
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.quiz)
            Spacer()
            Text(status)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
                .contentTransition(.numericText())
        }
    }

    // MARK: Odpovídání a vyhodnocování

    private func choiceTile(_ option: SocialPoll.Option, index: Int, enabled: Bool) -> some View {
        Button {
            guard !sent, !poll.voted else { return }
            sent = true
            tapped += 1
            onVote([option.id])
        } label: {
            tile(option, index: index, selected: false)
        }
        .buttonStyle(SocialTileStyle())
        .disabled(!enabled)
        .accessibilityLabel(option.label)
    }

    /// Vybraná dlaždice pulzuje, ostatní jsou ztlumené. Nic neprozrazuje, jestli je správně.
    private func pendingTile(_ option: SocialPoll.Option, index: Int) -> some View {
        let selected = poll.myVotes.contains(option.id)
        return tile(option, index: index, selected: selected)
            .modifier(QuizPulse(active: selected && !reduceMotion))
            .opacity(selected ? 1 : 0.4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(option.label)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func tile(_ option: SocialPoll.Option, index: Int, selected: Bool) -> some View {
        HStack(spacing: 10) {
            Text(Self.letter(index))
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(selected ? .black : Theme.quiz)
                .frame(width: 24, height: 24)
                .background(selected ? Theme.quiz : Theme.quiz.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(option.label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 46)
        .background(selected ? Theme.quiz.opacity(0.14) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(selected ? Theme.quiz.opacity(0.7) : .clear, lineWidth: 1)
        }
        .contentShape(Rectangle())
    }

    // MARK: Odhaleno

    private func resultRow(_ option: SocialPoll.Option, correct: Int, mine: Int?) -> some View {
        let share = poll.share(option)
        let isCorrect = option.id == correct
        let wrongMine = option.id == mine && !isCorrect
        let tint: Color? = isCorrect ? Theme.positive : wrongMine ? Theme.negative : nil
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Group {
                    if isCorrect {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 16))
                    } else if wrongMine {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 16))
                    } else {
                        Image(systemName: "circle.fill").font(.system(size: 6)).foregroundStyle(.white.opacity(0.25))
                    }
                }
                .foregroundStyle(tint ?? .white)
                .frame(width: 18)
                Text(option.label)
                    .font(.system(size: 16, weight: tint == nil ? .medium : .bold))
                    .foregroundStyle(.white.opacity(tint == nil ? 0.7 : 1))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Text(share, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 20, weight: .black).monospacedDigit())
                    .foregroundStyle(tint ?? .white.opacity(0.8))
                    .contentTransition(.numericText(value: share))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08))
                    Capsule()
                        .fill(tint ?? .white.opacity(0.3))
                        .frame(width: grown ? max(share > 0 ? 4 : 0, geo.size.width * share) : 0)
                }
            }
            .frame(height: 4)
            .padding(.leading, 28)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background((tint ?? .white).opacity(tint == nil ? 0.04 : 0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder((tint ?? .clear).opacity(0.6), lineWidth: 1)
        }
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(option.label), \(Int((share * 100).rounded())) procent"
                + (isCorrect ? ", \(SocialQuizCopy.correct)" : "")
                + (wrongMine ? ", \(SocialQuizCopy.wrong)" : "")
                + (option.id == mine ? ", \(SocialQuizCopy.mine)" : "")
        )
    }

    private func explanationBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 13))
                .foregroundStyle(Theme.quiz)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.quiz.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .transition(.opacity)
    }

    // MARK: Pata

    private func footer(_ state: QuizState, over: Bool) -> some View {
        HStack(spacing: 6) {
            if state == .pending {
                ProgressView()
                    .controlSize(.mini)
                    .tint(.white.opacity(0.55))
            }
            Text(footerText(state, over: over))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func footerText(_ state: QuizState, over: Bool) -> String {
        switch state {
        case .answering:
            isMine ? SocialQuizCopy.author(poll.voters) : SocialQuizCopy.answers(poll.voters) + (over ? "" : " · " + SocialQuizCopy.pick)
        case .pending:
            SocialQuizCopy.pending
        case .revealed:
            poll.communityCorrectShare.map { SocialQuizCopy.community($0) } ?? SocialQuizCopy.answers(poll.voters)
        case .authorView:
            SocialQuizCopy.author(poll.voters)
        }
    }

    static func letter(_ index: Int) -> String {
        String(UnicodeScalar(UInt8(65 + min(max(index, 0), 25))))
    }
}

/// Jemné pulzování vybrané odpovědi, dokud server nevyhodnotí.
private struct QuizPulse: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        if active {
            content.phaseAnimator([false, true]) { view, phase in
                view
                    .scaleEffect(phase ? 1.015 : 1)
                    .opacity(phase ? 0.7 : 1)
            } animation: { _ in .easeInOut(duration: 0.7) }
        } else {
            content
        }
    }
}

#Preview("Kvíz: všechny stavy") {
    let options = [
        SocialPoll.Option(id: 1, label: "60", votes: 0),
        SocialPoll.Option(id: 2, label: "170", votes: 0),
        SocialPoll.Option(id: 3, label: "180", votes: 0)
    ]
    let hidden = SocialPoll(options: options, voters: 12, myVotes: [], multiple: false, anonymous: false, changeable: false,
                            closesAt: nil, closed: false, mode: .quiz, resultsHidden: true)
    var pending = hidden
    pending.apply([2])
    var revealed = hidden
    revealed.options = [
        SocialPoll.Option(id: 1, label: "60", votes: 2),
        SocialPoll.Option(id: 2, label: "170", votes: 3),
        SocialPoll.Option(id: 3, label: "180", votes: 8)
    ]
    revealed.voters = 13
    revealed.myVotes = [2]
    revealed.correctOptionId = 3
    revealed.explanation = "Tři trojité dvacítky: 3 × 60 = 180."
    revealed.resultsHidden = false
    var author = revealed
    author.myVotes = []
    author.voters = 12
    author.options[1].votes = 2
    return ScrollView {
        VStack(spacing: 16) {
            SocialQuizCard(poll: hidden, isMine: false, onVote: { _ in })
            SocialQuizCard(poll: pending, isMine: false, onVote: { _ in })
            SocialQuizCard(poll: revealed, isMine: false, onVote: { _ in })
            SocialQuizCard(poll: author, isMine: true, onVote: { _ in })
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}

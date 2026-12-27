import SwiftUI

/// Anketa přímo v kartě příspěvku, bez vlastního rámečku: odpovědi jsou řádky pod otázkou.
/// Před hlasováním se na řádek ťuká (vpravo kolečko, u více odpovědí čtvereček); po hlasování
/// (nebo po konci) se každý řádek zleva zaplní podle procent, tvoje odpověď žlutě.
struct SocialPollView: View {
    var postID: String
    var poll: SocialPoll
    var onVote: ([Int]) async -> Void
    /// Měním hlas: odpovědi jsou zase k výběru (zapíná se z menu ⋯ v kartě).
    @Binding var changing: Bool
    /// Seznam, kdo hlasoval (otevírá se z menu ⋯ v kartě).
    @Binding var showVoters: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Výběr u ankety s více odpověďmi, než se odešle.
    @State private var picked: Set<Int> = []
    @State private var voted = 0
    @State private var tapped = 0
    /// Výplně výsledků vyrostou z nuly, až se ukážou.
    @State private var grown = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.success, trigger: voted)
        .sensoryFeedback(.selection, trigger: tapped)
        .steadySheet(isPresented: $showVoters) {
            SocialPollVotersSheet(postID: postID, poll: poll)
                .presentationDetents([.medium, .large])
                .presentationBackground(.black)
        }
    }

    private func isOver(_ now: Date) -> Bool { poll.isOver(now) }
    private func showsResults(_ now: Date) -> Bool { (poll.voted || isOver(now)) && !changing }

    /// Vítěz ukončené ankety, nebo vedoucí odpověď probíhající (při remíze nikdo).
    private var leader: Int? {
        guard let top = poll.options.map(\.votes).max(), top > 0 else { return nil }
        let leaders = poll.options.filter { $0.votes == top }
        return leaders.count == 1 ? leaders[0].id : nil
    }

    private func content(now: Date) -> some View {
        let results = showsResults(now)
        let over = isOver(now)
        return VStack(alignment: .leading, spacing: 10) {
            VStack(spacing: 8) {
                ForEach(Array(poll.options.enumerated()), id: \.element.id) { index, option in
                    if results {
                        resultRow(option, index: index, over: over)
                    } else {
                        choiceRow(option)
                    }
                }
            }
            if poll.multiple && !results {
                Button {
                    submit(Array(picked))
                } label: {
                    Text(picked.isEmpty ? "Vyber odpovědi" : (changing ? "Uložit hlas" : "Hlasovat"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(picked.isEmpty ? .white.opacity(0.4) : .black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(picked.isEmpty ? Color.white.opacity(0.08) : Theme.brand, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                .disabled(picked.isEmpty)
            }
            footer(now: now, results: results, over: over)
                .padding(.horizontal, 4)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: results)
        .animation(.snappy, value: picked)
        .onAppear { if results { grown = true } }
        .onChange(of: changing) { _, now in
            picked = now && poll.multiple ? Set(poll.myVotes) : []
        }
        .onChange(of: results) { _, now in
            if now {
                grown = false
                Task { @MainActor in
                    // Řádky se nejdřív přepnou na výsledky a pak se postupně zaplní.
                    try? await Task.sleep(for: .milliseconds(60))
                    grown = true
                }
            }
        }
    }

    // MARK: Výběr

    private func choiceRow(_ option: SocialPoll.Option) -> some View {
        let selected = poll.multiple ? picked.contains(option.id) : (changing && poll.myVotes.contains(option.id))
        return Button {
            tapped += 1
            if poll.multiple {
                if picked.contains(option.id) { picked.remove(option.id) } else { picked.insert(option.id) }
            } else {
                submit([option.id])
            }
        } label: {
            SocialPollRow(label: option.label, selected: selected, square: poll.multiple)
        }
        .buttonStyle(SocialPollPressStyle())
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Výsledky

    private func resultRow(_ option: SocialPoll.Option, index: Int, over: Bool) -> some View {
        let share = poll.share(option)
        let mine = poll.myVotes.contains(option.id)
        let leading = option.id == leader
        return SocialPollRow(
            label: option.label,
            result: .init(share: share, mine: mine, leading: leading, won: leading && over, grown: grown, delay: reduceMotion ? 0 : Double(index) * 0.07)
        )
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(option.label), \(Int((share * 100).rounded())) procent, \(Self.votes(option.votes))\(mine ? ", tvůj hlas" : "")")
    }

    // MARK: Pata

    /// Pod anketou jeden tichý řádek: kdo hlasoval a kolik zbývá; akce jsou v menu ⋯ příspěvku.
    /// Běžící anketa má před ním živou tečku. Při změně hlasu je tu navíc Zrušit.
    private func footer(now: Date, results: Bool, over: Bool) -> some View {
        HStack(spacing: 8) {
            if !over {
                SocialPollLiveDot()
            }
            Text(changing ? "Vyber novou odpověď" : Self.status(poll: poll, now: now))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if changing {
                Button("Zrušit") { changing = false }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .buttonStyle(.plain)
                    .fixedSize()
            }
        }
    }

    /// „12 hlasujících · anonymní · zbývá 2 dny“, po konci „… · ukončeno“.
    static func status(poll: SocialPoll, now: Date = .now) -> String {
        var line = summary(voters: poll.voters, anonymous: poll.anonymous, multiple: poll.multiple)
        if poll.isOver(now) {
            line += " · ukončeno"
        } else if let close = poll.closeDate {
            line += " · " + remaining(until: close, now: now)
        }
        return line
    }

    /// „12 hlasujících · anonymní · více odpovědí“.
    static func summary(voters: Int, anonymous: Bool, multiple: Bool) -> String {
        var parts = [Self.voters(voters)]
        if anonymous { parts.append("anonymní") }
        if multiple { parts.append("více odpovědí") }
        return parts.joined(separator: " · ")
    }

    private func submit(_ options: [Int]) {
        changing = false
        picked = []
        voted += 1
        Task { await onVote(options) }
    }

    // MARK: Texty

    static func votes(_ n: Int) -> String {
        "\(n) " + (n == 1 ? "hlas" : (2...4).contains(n) ? "hlasy" : "hlasů")
    }

    static func voters(_ n: Int) -> String {
        "\(n) " + (n == 1 ? "hlasující" : (2...4).contains(n) ? "hlasující" : "hlasujících")
    }

    static func remaining(until date: Date, now: Date = .now) -> String {
        // Zaokrouhleně: čerstvá třídenní anketa ukáže „3 dny“, ne „2 dny“.
        let seconds = max(0, date.timeIntervalSince(now))
        let minutes = Int((seconds / 60).rounded())
        let hours = Int((seconds / 3600).rounded())
        let days = Int((seconds / 86400).rounded())
        if seconds >= 86400 { return "zbývá \(days) " + (days == 1 ? "den" : (2...4).contains(days) ? "dny" : "dní") }
        if seconds >= 3600 { return "zbývá \(hours) h" }
        if seconds >= 60 { return "zbývá \(max(1, minutes)) min" }
        return "končí"
    }
}

// MARK: - Sdílené kousky (feed i náhled v editoru)

/// Jedna odpověď ankety. Bez výsledku je to tlačítko s kolečkem vpravo; s výsledkem se řádek
/// zleva zaplní podle podílu a vpravo jsou procenta.
struct SocialPollRow: View {
    struct Result {
        var share: Double
        var mine: Bool
        var leading: Bool
        /// Vítěz ukončené ankety: poháreček.
        var won: Bool
        /// Výplň už vyrostla (z nuly při prvním ukázání).
        var grown: Bool
        /// Řádky se plní jeden po druhém.
        var delay: Double = 0
    }

    var label: String
    var selected: Bool = false
    var square: Bool = false
    var placeholder: Bool = false
    var result: Result? = nil

    private static let radius: CGFloat = 14

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 16, weight: emphasised ? .bold : .medium))
                .foregroundStyle(.white.opacity(placeholder ? 0.3 : (result == nil || emphasised ? 1 : 0.8)))
                .multilineTextAlignment(.leading)
                .lineLimit(placeholder ? 1 : nil)
            if let result, result.mine {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.brand)
                    .transition(.scale.combined(with: .opacity))
            }
            if let result, result.won {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.brand)
            }
            Spacer(minLength: 10)
            if let result {
                Text(result.grown ? result.share : 0, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 17, weight: .heavy).monospacedDigit())
                    .foregroundStyle(result.mine ? Theme.brand : .white.opacity(result.leading ? 1 : 0.7))
                    .contentTransition(.numericText(value: result.grown ? result.share : 0))
                    .animation(.easeOut(duration: 0.7).delay(result.delay), value: result.grown)
            } else {
                SocialPollMark(on: selected, square: square, size: 22)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 50)
        .background {
            ZStack(alignment: .leading) {
                shape.fill(.white.opacity(selected ? 0.1 : 0.06))
                if let result {
                    GeometryReader { geo in
                        let width = result.grown ? max(result.share > 0 ? Self.radius : 0, geo.size.width * result.share) : 0
                        shape
                            .fill(fill(result))
                            .frame(width: width)
                            .animation(.spring(response: 0.8, dampingFraction: 0.82).delay(result.delay), value: result.grown)
                            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: result.share)
                    }
                }
            }
        }
        .overlay {
            shape.strokeBorder(border, lineWidth: 1)
        }
        .clipShape(shape)
        .contentShape(shape)
    }

    private var emphasised: Bool { result.map { $0.mine || $0.won } ?? selected }

    private var border: Color {
        if selected || result?.mine == true { return Theme.brand.opacity(0.55) }
        return .white.opacity(0.07)
    }

    private func fill(_ result: Result) -> AnyShapeStyle {
        if result.mine {
            return AnyShapeStyle(LinearGradient(colors: [Theme.brand.opacity(0.38), Theme.brand.opacity(0.2)], startPoint: .leading, endPoint: .trailing))
        }
        return AnyShapeStyle(Color.white.opacity(result.leading ? 0.17 : 0.09))
    }
}

/// Stisk odpovědi: řádek se zmáčkne a trochu ztmavne.
struct SocialPollPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Zelená tečka běžící ankety: jemně pulzuje, že se dá hlasovat.
struct SocialPollLiveDot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if !reduceMotion {
                Circle()
                    .fill(Theme.positive.opacity(0.5))
                    .phaseAnimator([false, true]) { dot, phase in
                        dot.scaleEffect(phase ? 2.4 : 1).opacity(phase ? 0 : 0.8)
                    } animation: { phase in
                        phase ? .easeOut(duration: 1.4) : .linear(duration: 0)
                    }
            }
            Circle().fill(Theme.positive)
        }
        .frame(width: 7, height: 7)
        .accessibilityHidden(true)
    }
}

/// Kolečko odpovědi; vybrané je žluté s fajfkou.
struct SocialPollMark: View {
    var on: Bool
    var square: Bool = false
    var size: CGFloat = 20

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: square ? size * 0.28 : size / 2, style: .continuous)
        ZStack {
            if on {
                shape.fill(Theme.brand)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .heavy))
                    .foregroundStyle(.black)
                    .transition(.scale.combined(with: .opacity))
            } else {
                shape.strokeBorder(.white.opacity(0.3), lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: on)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Rámeček přílohy v příspěvku, stejný jako u karty zápasu.
    func socialAttachmentFrame() -> some View {
        padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.14), Color(white: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }
}

/// Kdo hlasoval pro kterou odpověď (anketa, která není anonymní, a kvíz).
struct SocialPollVotersSheet: View {
    var postID: String
    var poll: SocialPoll

    @State private var groups: [SocialPollVoters]?
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            List {
                if let groups {
                    ForEach(poll.options) { option in
                        let voters = groups.first { $0.optionId == option.id }?.voters ?? []
                        Section {
                            if voters.isEmpty {
                                Text("Nikdo")
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                            ForEach(voters, id: \.publicId) { author in
                                HStack(spacing: 10) {
                                    SocialAvatar(author: author, size: 32)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(author.displayName)
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("@\(author.username)")
                                            .font(.system(size: 12))
                                            .foregroundStyle(.white.opacity(0.5))
                                    }
                                }
                            }
                        } header: {
                            HStack {
                                Text(option.label)
                                Spacer()
                                Text(SocialPollView.votes(option.votes))
                            }
                        }
                        .listRowBackground(Color.white.opacity(0.06))
                    }
                } else if let failure {
                    Text(failure).foregroundStyle(.orange)
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Kdo hlasoval")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
        .task {
            guard let api = SocialAPI() else { return }
            do {
                groups = try await api.pollVoters(postID)
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

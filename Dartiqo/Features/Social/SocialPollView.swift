import SwiftUI

/// Anketa v kartě příspěvku, ve stejném stylu jako karta zápasu: šedý rámeček,
/// žlutý nadpis, jednoduché řádky. Před hlasováním jsou odpovědi tlačítka s kolečkem,
/// po hlasování (nebo po konci) procenta jako skóre a tenký pruh pod každou odpovědí.
struct SocialPollView: View {
    var postID: String
    var poll: SocialPoll
    var onVote: ([Int]) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Výběr u ankety s více odpověďmi, než se odešle.
    @State private var picked: Set<Int> = []
    /// Měním hlas: odpovědi jsou zase k výběru.
    @State private var changing = false
    @State private var showVoters = false
    @State private var voted = 0
    /// Pruhy výsledků vyrostou z nuly, až se ukážou.
    @State private var grown = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.success, trigger: voted)
        .sheet(isPresented: $showVoters) {
            SocialPollVotersSheet(postID: postID, poll: poll)
                .presentationDetents([.medium, .large])
                .presentationBackground(.black)
        }
    }

    private func isOver(_ now: Date) -> Bool { poll.closed || poll.closeDate <= now }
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
        return VStack(alignment: .leading, spacing: 12) {
            SocialPollHeader(status: over ? "Ukončeno" : Self.remaining(until: poll.closeDate, now: now))
            VStack(spacing: 8) {
                ForEach(poll.options) { option in
                    if results {
                        resultRow(option, over: over)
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
                        .frame(height: 42)
                        .background(picked.isEmpty ? Color.white.opacity(0.08) : Theme.brand, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                .disabled(picked.isEmpty)
            }
            footer(results: results, over: over)
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: results)
        .animation(.snappy, value: picked)
        .onAppear { if results { grown = true } }
        .onChange(of: results) { _, now in
            if now {
                grown = false
                withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.85).delay(0.05)) { grown = true }
            }
        }
    }

    // MARK: Výběr

    private func choiceRow(_ option: SocialPoll.Option) -> some View {
        let selected = poll.multiple ? picked.contains(option.id) : (changing && poll.myVotes.contains(option.id))
        return Button {
            if poll.multiple {
                if picked.contains(option.id) { picked.remove(option.id) } else { picked.insert(option.id) }
            } else {
                submit([option.id])
            }
        } label: {
            SocialPollChoice(label: option.label, selected: selected, square: poll.multiple)
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Výsledky

    /// Řádek jako hráč v kartě zápasu: ikonka, odpověď, procenta jako skóre.
    private func resultRow(_ option: SocialPoll.Option, over: Bool) -> some View {
        let share = poll.share(option)
        let mine = poll.myVotes.contains(option.id)
        let winner = option.id == leader
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Group {
                    if mine {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.brand)
                    } else if winner && over {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.brand)
                    } else {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .foregroundStyle(.white.opacity(0.25))
                    }
                }
                .frame(width: 18)
                Text(option.label)
                    .font(.system(size: 16, weight: mine || winner ? .bold : .medium))
                    .foregroundStyle(.white.opacity(mine || winner ? 1 : 0.75))
                    .multilineTextAlignment(.leading)
                if winner && over && mine {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.brand)
                }
                Spacer(minLength: 8)
                Text(share, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 22, weight: .black).monospacedDigit())
                    .foregroundStyle(mine ? Theme.brand : .white)
                    .contentTransition(.numericText(value: share))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08))
                    Capsule()
                        .fill(mine ? Theme.brand : .white.opacity(winner ? 0.55 : 0.3))
                        .frame(width: grown ? max(share > 0 ? 4 : 0, geo.size.width * share) : 0)
                }
            }
            .frame(height: 4)
            .padding(.leading, 28)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.85), value: grown)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: share)
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(option.label), \(Int((share * 100).rounded())) procent, \(Self.votes(option.votes))\(mine ? ", tvůj hlas" : "")")
    }

    // MARK: Pata

    private func footer(results: Bool, over: Bool) -> some View {
        HStack(spacing: 12) {
            Text(Self.summary(voters: poll.voters, anonymous: poll.anonymous, multiple: poll.multiple))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if changing {
                if poll.voted {
                    footerButton("Stáhnout hlas") { submit([]) }
                }
                footerButton("Zrušit") { changing = false; picked = [] }
            } else {
                if !poll.anonymous && poll.voters > 0 && results {
                    footerButton("Kdo hlasoval") { showVoters = true }
                }
                if poll.voted && poll.changeable && !over {
                    footerButton("Změnit") {
                        picked = Set(poll.myVotes)
                        changing = true
                    }
                }
            }
        }
    }

    private func footerButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(Theme.brand)
            .buttonStyle(.plain)
            .fixedSize()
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
        onVote(options)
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

/// Hlavička ankety jako u karty zápasu: žlutý nadpis vlevo, stav vpravo.
struct SocialPollHeader: View {
    var status: String

    var body: some View {
        HStack {
            Label("Anketa", systemImage: "chart.bar.fill")
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.brand)
            Spacer()
            Text(status)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
                .contentTransition(.numericText())
        }
    }
}

/// Odpověď, na kterou jde klepnout: kolečko (u více odpovědí čtvereček) a text.
struct SocialPollChoice: View {
    var label: String
    var selected: Bool = false
    var square: Bool = false
    var placeholder: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            SocialPollMark(on: selected, square: square)
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(placeholder ? 0.3 : 0.9))
                .multilineTextAlignment(.leading)
                .lineLimit(placeholder ? 1 : nil)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 46)
        .background(selected ? Theme.brand.opacity(0.12) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(selected ? Theme.brand.opacity(0.6) : .clear, lineWidth: 1)
        }
        .contentShape(Rectangle())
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

/// Kdo hlasoval pro kterou odpověď (jen u ankety, která není anonymní).
private struct SocialPollVotersSheet: View {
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

import SwiftUI

/// Anketa v kartě příspěvku. Před hlasováním jsou odpovědi tlačítka,
/// po hlasování (nebo po konci) se z nich stanou pruhy s procenty.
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

    private var showsResults: Bool { (poll.voted || poll.isOver) && !changing }
    private var winner: Int? {
        guard poll.isOver, let top = poll.options.map(\.votes).max(), top > 0 else { return nil }
        let leaders = poll.options.filter { $0.votes == top }
        return leaders.count == 1 ? leaders[0].id : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if poll.multiple && !showsResults {
                Label("Můžeš vybrat víc odpovědí", systemImage: "checklist")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            VStack(spacing: 8) {
                ForEach(poll.options) { option in
                    if showsResults {
                        resultRow(option)
                    } else {
                        choiceRow(option)
                    }
                }
            }
            if poll.multiple && !showsResults {
                Button {
                    submit(Array(picked))
                } label: {
                    Text(picked.isEmpty ? "Vyber odpovědi" : (changing ? "Uložit hlas" : "Hlasovat"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(picked.isEmpty ? .white.opacity(0.4) : .black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(picked.isEmpty ? .white.opacity(0.08) : Theme.brand, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                .disabled(picked.isEmpty)
            }
            footer
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: showsResults)
        .animation(.snappy, value: picked)
        .sensoryFeedback(.success, trigger: voted)
        .sheet(isPresented: $showVoters) {
            SocialPollVotersSheet(postID: postID, poll: poll)
                .presentationDetents([.medium, .large])
                .presentationBackground(.black)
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
            HStack(spacing: 10) {
                if poll.multiple {
                    Image(systemName: selected ? "checkmark.square.fill" : "square")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selected ? Theme.brand : .white.opacity(0.4))
                }
                Text(option.label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 46)
            .background(selected ? Theme.brand.opacity(0.14) : .white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Theme.brand : .white.opacity(0.16), lineWidth: selected ? 1.5 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Výsledky

    private func resultRow(_ option: SocialPoll.Option) -> some View {
        let share = poll.share(option)
        let mine = poll.myVotes.contains(option.id)
        let leading = option.id == winner
        let accent = mine || leading
        return HStack(spacing: 8) {
            Text(option.label)
                .font(.system(size: 15, weight: accent ? .bold : .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            if mine {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .accessibilityLabel("Tvůj hlas")
            }
            if leading {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .accessibilityLabel("Vítězná odpověď")
            }
            Spacer(minLength: 8)
            Text(share, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 15, weight: .bold).monospacedDigit())
                .foregroundStyle(accent ? Theme.brand : .white.opacity(0.7))
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 46)
        .background(alignment: .leading) {
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent ? Theme.brand.opacity(0.32) : .white.opacity(0.12))
                    .frame(width: max(share > 0 ? 14 : 0, geo.size.width * share))
            }
        }
        .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .transition(.opacity)
        .accessibilityElement(children: .combine)
    }

    // MARK: Pata

    private var footer: some View {
        HStack(spacing: 6) {
            Text(summary)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 6)
            if changing {
                if poll.voted {
                    footerButton("Stáhnout") { submit([]) }
                }
                footerButton("Zrušit") { changing = false; picked = [] }
            } else {
                if poll.voted && poll.changeable && !poll.isOver {
                    footerButton("Změnit hlas") {
                        picked = Set(poll.myVotes)
                        changing = true
                    }
                }
                if !poll.anonymous && poll.voters > 0 && showsResults {
                    footerButton("Kdo hlasoval") { showVoters = true }
                }
            }
        }
        .padding(.top, 2)
    }

    private func footerButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Theme.brand)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.brand.opacity(0.12), in: Capsule())
            .fixedSize()
    }

    /// „12 hlasů · zbývá 2 dny · anonymní“
    private var summary: String {
        var parts = [Self.votes(poll.voters)]
        parts.append(poll.isOver ? "Hlasování skončilo" : Self.remaining(until: poll.closeDate))
        if poll.anonymous { parts.append("anonymní") }
        return parts.joined(separator: " · ")
    }

    private func submit(_ options: [Int]) {
        changing = false
        picked = []
        voted += 1
        onVote(options)
    }

    static func votes(_ n: Int) -> String {
        "\(n) " + (n == 1 ? "hlas" : (2...4).contains(n) ? "hlasy" : "hlasů")
    }

    static func remaining(until date: Date, now: Date = .now) -> String {
        // Zaokrouhleně: čerstvá třídenní anketa ukáže „3 dny“, ne „2 dny“.
        let seconds = max(0, date.timeIntervalSince(now))
        let minutes = Int((seconds / 60).rounded())
        let hours = Int((seconds / 3600).rounded())
        let days = Int((seconds / 86400).rounded())
        if seconds >= 86400 { return "zbývá \(days) " + (days == 1 ? "den" : (2...4).contains(days) ? "dny" : "dní") }
        if seconds >= 3600 { return "zbývá \(hours) h" }
        return "zbývá \(max(1, minutes)) min"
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

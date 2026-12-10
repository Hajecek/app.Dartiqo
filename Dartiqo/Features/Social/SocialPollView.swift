import SwiftUI

/// Anketa v kartě příspěvku jako šipkový terč. Před hlasováním je terč klasický
/// a odpovědi jsou řádky s terčíky; po hlasování (nebo po konci) se pás doublů
/// rozdělí na barevné výseče podle hlasů a moje odpovědi dostanou zásah.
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
    /// Výseče a pruhy výsledků se rozjedou z nuly, až se ukážou.
    @State private var grown = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: voted)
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

    private var shares: [Double]? {
        let total = poll.options.reduce(0) { $0 + $1.votes }
        guard total > 0 else { return nil }
        return poll.options.map { Double($0.votes) / Double(total) }
    }

    private var myIndices: Set<Int> {
        Set(poll.options.indices.filter { poll.myVotes.contains(poll.options[$0].id) })
    }

    private func content(now: Date) -> some View {
        let results = showsResults(now)
        let over = isOver(now)
        return VStack(alignment: .leading, spacing: 14) {
            header(now: now, over: over)
            HStack(alignment: .center, spacing: 16) {
                SocialPollBoard(
                    shares: results ? shares : nil,
                    hits: results ? myIndices : [],
                    progress: results ? (grown ? 1 : 0) : 1
                )
                .frame(width: 118, height: 118)
                .animation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.85), value: grown)
                .animation(.spring(response: 0.6, dampingFraction: 0.85), value: shares)
                scoreboard(results: results, over: over)
            }
            VStack(spacing: 8) {
                ForEach(Array(poll.options.enumerated()), id: \.element.id) { index, option in
                    if results {
                        resultRow(option, index: index, over: over)
                    } else {
                        choiceRow(option, index: index)
                    }
                }
            }
            if poll.multiple && !results {
                Button {
                    submit(Array(picked))
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "scope")
                        Text(picked.isEmpty ? "Vyber odpovědi" : (changing ? "Uložit hlas" : "Hodit \(picked.count) " + (picked.count == 1 ? "šipku" : (2...4).contains(picked.count) ? "šipky" : "šipek")))
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(picked.isEmpty ? .white.opacity(0.4) : .black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background {
                        Capsule().fill(picked.isEmpty ? AnyShapeStyle(.white.opacity(0.08)) : AnyShapeStyle(SocialPollStyle.fill))
                    }
                }
                .buttonStyle(SocialTileStyle())
                .disabled(picked.isEmpty)
            }
            footer(results: results, over: over)
        }
        .padding(14)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(white: 0.06))
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(RadialGradient(colors: [DartBoard.red.opacity(over ? 0.04 : 0.14), .clear], center: UnitPoint(x: 0.2, y: 0.25), startRadius: 0, endRadius: 200))
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.white.opacity(0.09), lineWidth: 1)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: results)
        .animation(.snappy, value: picked)
        .onAppear { if results { grown = true } }
        .onChange(of: results) { _, now in
            if now {
                grown = false
                withAnimation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.85).delay(0.05)) { grown = true }
            }
        }
    }

    // MARK: Hlavička

    private func header(now: Date, over: Bool) -> some View {
        HStack(spacing: 8) {
            Label("Anketa", systemImage: "target")
                .font(.system(size: 11, weight: .heavy))
                .kerning(0.8)
                .textCase(.uppercase)
                .foregroundStyle(DartBoard.cream)
            Spacer(minLength: 6)
            HStack(spacing: 6) {
                if over {
                    Image(systemName: "flag.checkered")
                        .font(.system(size: 9, weight: .bold))
                    Text("Ukončeno")
                } else {
                    LiveDot()
                    Text(Self.remaining(until: poll.closeDate, now: now))
                        .contentTransition(.numericText())
                }
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(over ? .white.opacity(0.5) : .white.opacity(0.85))
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(.white.opacity(over ? 0.05 : 0.08), in: Capsule())
        }
    }

    /// Vedle terče: počet hlasujících jako skóre a kdo vede.
    private func scoreboard(results: Bool, over: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(poll.voters)")
                .font(.system(size: 40, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(poll.voters)))
            Text(Self.votersWord(poll.voters))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, -6)
            Group {
                if results, let leader, let index = poll.options.firstIndex(where: { $0.id == leader }) {
                    HStack(spacing: 6) {
                        Image(systemName: over ? "trophy.fill" : "flame.fill")
                            .foregroundStyle(DartBoard.color(index))
                        Text((over ? "Vyhrála " : "Vede ") + poll.options[index].label)
                            .lineLimit(1)
                    }
                } else if results {
                    Label(poll.voters == 0 ? "Nikdo nehlasoval" : "Zatím remíza", systemImage: "equal.circle.fill")
                } else {
                    Label(poll.multiple ? "Hoď na víc odpovědí" : "Hoď svůj hlas", systemImage: "scope")
                }
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.top, 4)
            HStack(spacing: 8) {
                if poll.anonymous { Label("Anonymní", systemImage: "eye.slash.fill") }
                if poll.multiple { Label("Více odpovědí", systemImage: "checklist") }
                if !poll.changeable { Label("Bez změny", systemImage: "lock.fill") }
            }
            .labelStyle(PollMetaLabel())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Výběr

    private func choiceRow(_ option: SocialPoll.Option, index: Int) -> some View {
        let selected = poll.multiple ? picked.contains(option.id) : (changing && poll.myVotes.contains(option.id))
        let color = DartBoard.color(index)
        return Button {
            if poll.multiple {
                if picked.contains(option.id) { picked.remove(option.id) } else { picked.insert(option.id) }
            } else {
                submit([option.id])
            }
        } label: {
            HStack(spacing: 12) {
                SocialPollTarget(index: index, hit: selected, square: poll.multiple)
                Text(option.label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if !poll.multiple && !selected {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.25))
                }
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 50)
            .background(selected ? color.opacity(0.16) : .white.opacity(0.05), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(selected ? color : .white.opacity(0.10), lineWidth: selected ? 1.5 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Výsledky

    private func resultRow(_ option: SocialPoll.Option, index: Int, over: Bool) -> some View {
        let share = poll.share(option)
        let mine = poll.myVotes.contains(option.id)
        let leading = option.id == leader
        let color = DartBoard.color(index)
        return HStack(spacing: 12) {
            SocialPollTarget(index: index, hit: mine, square: poll.multiple)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text(option.label)
                        .font(.system(size: 15, weight: mine || leading ? .bold : .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                    if leading {
                        Image(systemName: over ? "trophy.fill" : "flame.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(color)
                            .accessibilityHidden(true)
                    }
                    Spacer(minLength: 6)
                    Text(Self.votes(option.votes))
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.45))
                        .contentTransition(.numericText())
                }
                // Pás jako double pole: tenký a v barvě výseče.
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.08))
                        Capsule()
                            .fill(color.opacity(mine || leading ? 1 : 0.7))
                            .frame(width: grown ? max(share > 0 ? 6 : 0, geo.size.width * share) : 0)
                    }
                }
                .frame(height: 6)
            }
            Text(share, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 17, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(mine || leading ? color : .white.opacity(0.75))
                .frame(minWidth: 44, alignment: .trailing)
                .contentTransition(.numericText(value: share))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(mine ? color.opacity(0.10) : .white.opacity(0.04), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(mine ? color.opacity(0.7) : .clear, lineWidth: 1)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.82).delay(Double(index) * 0.06), value: grown)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: share)
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(option.label), \(Int((share * 100).rounded())) procent, \(Self.votes(option.votes))\(mine ? ", tvůj hlas" : "")")
    }

    // MARK: Pata

    @ViewBuilder
    private func footer(results: Bool, over: Bool) -> some View {
        let canChange = poll.voted && poll.changeable && !over
        let canSeeVoters = !poll.anonymous && poll.voters > 0 && results
        if changing || canChange || canSeeVoters {
            HStack(spacing: 6) {
                Spacer(minLength: 0)
                if changing {
                    if poll.voted {
                        footerButton("Stáhnout", icon: "arrow.uturn.backward") { submit([]) }
                    }
                    footerButton("Zrušit", icon: nil) { changing = false; picked = [] }
                } else {
                    if canSeeVoters {
                        footerButton("Kdo hlasoval", icon: "person.2.fill") { showVoters = true }
                    }
                    if canChange {
                        footerButton("Změnit", icon: "arrow.triangle.2.circlepath") {
                            picked = Set(poll.myVotes)
                            changing = true
                        }
                    }
                }
            }
        }
    }

    private func footerButton(_ title: String, icon: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon { Image(systemName: icon).font(.system(size: 10, weight: .bold)) }
                Text(title)
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Theme.brand)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(Theme.brand.opacity(0.12), in: Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .fixedSize()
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

    static func votersWord(_ n: Int) -> String {
        n == 1 || (2...4).contains(n) ? "hlasující" : "hlasujících"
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

/// Tečka „živě“: jemně pulzuje, dokud se hlasuje.
private struct LiveDot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(Color(red: 0.3, green: 0.9, blue: 0.45))
            .frame(width: 6, height: 6)
            .background {
                Circle()
                    .fill(Color(red: 0.3, green: 0.9, blue: 0.45).opacity(0.5))
                    .scaleEffect(pulse ? 2.4 : 1)
                    .opacity(pulse ? 0 : 0.8)
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { pulse = true }
            }
            .accessibilityHidden(true)
    }
}

/// Malá ikona a text v patě ankety.
private struct PollMetaLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.font(.system(size: 10, weight: .bold))
            configuration.title
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(.white.opacity(0.5))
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

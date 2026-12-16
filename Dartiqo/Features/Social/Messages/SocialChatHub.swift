import Charts
import SwiftUI

/// Conversation Hub: šipkařské centrum konverzace – Head to Head, výzvy, společné zápasy.
/// Data jsou jen ze skutečně dohraných online zápasů (počítal je server).
struct SocialChatHubView: View {
    let conversationId: String
    let other: SocialAuthor
    /// Odveta nebo nová výzva (otevře formulář výzvy v chatu).
    var onChallenge: () -> Void
    /// Akce na výzvě z hubu (přijmout, spustit…); vrátí id lobby k otevření.
    var onBattle: (SocialBattle, SocialBattle.Action) async -> String?
    /// Akce na Daily Duelu (hrát, odveta…) – provede ji chat.
    var onDuel: (SocialDuel, SocialDuel.Action) -> Void = { _, _ in }
    /// Nový Daily Duel (otevře formulář v chatu).
    var onNewDuel: () -> Void = {}

    @State private var hub: SocialConversationHub?
    @State private var history: [SocialHeadToHead.Match] = []
    @State private var nextOffset: Int?
    @State private var error: String?
    @State private var loadingMore = false
    @State private var onlineStart: OnlineStart?
    @State private var busy: Set<String> = []
    @State private var streakNotifications = true
    @State private var savingNotifications = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let hub {
                    matchup(hub)
                    if hub.headToHead.total > 0 {
                        comparison(hub.headToHead)
                        if hub.headToHead.trend.filter({ $0.me != nil || $0.them != nil }).count >= 2 { trend(hub.headToHead) }
                    } else {
                        emptyHint
                    }
                    if let streak = hub.streak { streakSection(streak) }
                    battles("Aktivní výzvy", hub.activeBattles)
                    battles("Naplánované zápasy", hub.scheduledBattles)
                    duels("Daily Duel", hub.activeDuels)
                    duels("Poslední duely", hub.recentDuels)
                    historySection(hub)
                } else if let error {
                    ContentUnavailableView("Head to Head se nenačetl", systemImage: "wifi.exclamationmark", description: Text(error))
                    Button("Zkusit znovu") { Task { await load() } }
                } else {
                    skeleton
                }
            }
            .padding(16)
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle("Head to Head")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .refreshable { await load() }
        .task { if hub == nil { await load() } }
        .modifier(SocialChatOnlineCover(start: $onlineStart))
        .preferredColorScheme(.dark)
    }

    private func load() async {
        guard let api = SocialAPI(account: DartiqoAccount.shared) else {
            error = "Přihlas se."
            return
        }
        do {
            let fresh = try await api.conversationHub(conversationId)
            hub = fresh
            streakNotifications = fresh.streakNotifications
            history = fresh.headToHead.history
            nextOffset = fresh.headToHead.nextOffset
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func loadMore() async {
        guard let offset = nextOffset, !loadingMore, let api = SocialAPI(account: DartiqoAccount.shared) else { return }
        loadingMore = true
        defer { loadingMore = false }
        if let page = try? await api.headToHead(conversationId, offset: offset) {
            history += page.history.filter { item in !history.contains { $0.id == item.id } }
            nextOffset = page.nextOffset
        }
    }

    // MARK: Matchup

    private func matchup(_ hub: SocialConversationHub) -> some View {
        let h2h = hub.headToHead
        return VStack(spacing: 14) {
            HStack(alignment: .center) {
                side(hub.me, wins: h2h.me.wins, leading: true)
                Spacer()
                VStack(spacing: 2) {
                    Text("\(h2h.me.wins) : \(h2h.them.wins)")
                        .font(.system(size: 40, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                    Text(h2h.total == 1 ? "1 zápas" : "\(h2h.total) zápasů")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                side(hub.other, wins: h2h.them.wins, leading: false)
            }
            if h2h.total > 0 {
                winBar(h2h)
                if h2h.streak.length > 0, let holder = h2h.streak.holder {
                    Label("\(holder == "me" ? "Ty" : (hub.other.first.isEmpty ? hub.other.displayName : hub.other.first)) · \(h2h.streak.length) \(h2h.streak.length == 1 ? "výhra" : (2...4).contains(h2h.streak.length) ? "výhry" : "výher") v řadě",
                          systemImage: "flame.fill")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.brand)
                }
            }
            HStack(spacing: 10) {
                // S otevřenou výzvou by server novou odmítl (jedna otevřená na dvojici): akce jsou u ní níž.
                if hub.friends, hub.activeBattles.isEmpty, hub.scheduledBattles.isEmpty {
                    SocialBattleButton(title: h2h.total > 0 ? "Odveta" : "Vyzvat", icon: "bolt.fill", prominent: true, action: onChallenge)
                }
                // Jeden rozehraný duel na dvojici (jinak server odmítne).
                if hub.friends, hub.activeDuels.isEmpty {
                    SocialBattleButton(title: "Daily Duel", icon: "target", action: onNewDuel)
                }
            }
        }
        .padding(18)
        .background(card)
        .accessibilityElement(children: .contain)
    }

    private func side(_ author: SocialAuthor, wins: Int, leading: Bool) -> some View {
        VStack(spacing: 6) {
            SocialAvatar(author: author, size: 64)
            Text(author.first.isEmpty ? author.displayName : author.first)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .frame(width: 90)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(author.displayName), \(wins) výher")
    }

    private func winBar(_ h2h: SocialHeadToHead) -> some View {
        GeometryReader { geo in
            let share = h2h.total > 0 ? CGFloat(h2h.me.wins) / CGFloat(h2h.total) : 0.5
            HStack(spacing: 3) {
                Capsule().fill(Theme.brand).frame(width: max(6, (geo.size.width - 3) * share))
                Capsule().fill(Theme.challenge)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    // MARK: Porovnání

    private func comparison(_ h2h: SocialHeadToHead) -> some View {
        VStack(spacing: 10) {
            header("Porovnání")
            row("Win rate", percent(h2h.me.winRate), percent(h2h.them.winRate), h2h.me.winRate, h2h.them.winRate)
            row("Průměr", SocialBattleFormat.decimal(h2h.me.average), SocialBattleFormat.decimal(h2h.them.average), h2h.me.average, h2h.them.average)
            row("First 9", SocialBattleFormat.decimal(h2h.me.first9Average), SocialBattleFormat.decimal(h2h.them.first9Average), h2h.me.first9Average, h2h.them.first9Average)
            row("180", "\(h2h.me.scores180)", "\(h2h.them.scores180)", Double(h2h.me.scores180), Double(h2h.them.scores180))
            row("Nejvyšší checkout", h2h.me.bestCheckout.map(String.init) ?? "–", h2h.them.bestCheckout.map(String.init) ?? "–",
                h2h.me.bestCheckout.map(Double.init), h2h.them.bestCheckout.map(Double.init))
            row("Checkout %", percent(h2h.me.checkoutPercent), percent(h2h.them.checkoutPercent), h2h.me.checkoutPercent, h2h.them.checkoutPercent)
            row("Nejlepší leg", h2h.me.bestLegDarts.map { "\($0) š." } ?? "–", h2h.them.bestLegDarts.map { "\($0) š." } ?? "–",
                h2h.me.bestLegDarts.map { -Double($0) }, h2h.them.bestLegDarts.map { -Double($0) })
            if h2h.longestStreak.length > 1 {
                Text("Nejdelší série: \(h2h.longestStreak.holder == "me" ? "ty" : "soupeř"), \(h2h.longestStreak.length)×")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(16)
        .background(card)
    }

    /// Řádek porovnání: lepší hodnota je zvýrazněná.
    private func row(_ title: String, _ left: String, _ right: String, _ a: Double?, _ b: Double?) -> some View {
        let leftBetter = (a ?? -.infinity) > (b ?? -.infinity)
        let rightBetter = (b ?? -.infinity) > (a ?? -.infinity)
        return HStack {
            Text(left)
                .foregroundStyle(leftBetter ? Theme.brand : .white)
                .frame(width: 80, alignment: .leading)
            Spacer()
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.55))
            Spacer()
            Text(right)
                .foregroundStyle(rightBetter ? Theme.challenge : .white)
                .frame(width: 80, alignment: .trailing)
        }
        .font(.subheadline.weight(.bold).monospacedDigit())
        .accessibilityElement(children: .combine)
    }

    private func percent(_ value: Double?) -> String {
        value.map { "\(SocialBattleFormat.decimal($0)) %" } ?? "–"
    }

    // MARK: Vývoj

    private func trend(_ h2h: SocialHeadToHead) -> some View {
        let points = Array(h2h.trend.enumerated())
        return VStack(alignment: .leading, spacing: 10) {
            header("Vývoj průměru")
            Chart {
                ForEach(points, id: \.offset) { index, point in
                    if let me = point.me {
                        LineMark(x: .value("Zápas", index + 1), y: .value("Průměr", me), series: .value("Hráč", "Ty"))
                            .foregroundStyle(Theme.brand)
                            .interpolationMethod(.monotone)
                    }
                    if let them = point.them {
                        LineMark(x: .value("Zápas", index + 1), y: .value("Průměr", them), series: .value("Hráč", "Soupeř"))
                            .foregroundStyle(Theme.challenge)
                            .interpolationMethod(.monotone)
                    }
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis { AxisMarks(position: .leading) { _ in AxisGridLine().foregroundStyle(.white.opacity(0.08)); AxisValueLabel().foregroundStyle(.white.opacity(0.5)) } }
            .frame(height: 140)
            HStack(spacing: 14) {
                Label("Ty", systemImage: "circle.fill").foregroundStyle(Theme.brand)
                Label("Soupeř", systemImage: "circle.fill").foregroundStyle(Theme.challenge)
            }
            .font(.caption2.weight(.bold))
        }
        .padding(16)
        .background(card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vývoj průměru za posledních \(h2h.trend.count) zápasů")
    }

    // MARK: Výzvy a historie

    @ViewBuilder
    private func battles(_ title: String, _ list: [SocialBattle]) -> some View {
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                header(title)
                ForEach(list) { battle in
                    SocialChatBattleCard(battle: battle, busy: busy.contains(battle.battleId)) { action in
                        guard case .battle(let b, let a) = action else { return }
                        Task {
                            busy.insert(b.battleId)
                            let match = await onBattle(b, a)
                            busy.remove(b.battleId)
                            if let match { onlineStart = .room(match) }
                            await load()
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    @ViewBuilder
    private func duels(_ title: String, _ list: [SocialDuel]) -> some View {
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                header(title)
                ForEach(list) { duel in
                    SocialChatDuelCard(duel: duel, result: duel.status == .completed) { action in
                        guard case .duel(let d, let a) = action else { return }
                        onDuel(d, a)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: Dart Streak

    private func streakSection(_ streak: SocialStreakDetails) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            header("Společná série")
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(streak.current > 0 && !streak.atRisk ? Theme.brand : .white.opacity(0.35))
                    .symbolEffect(.bounce, value: streak.current)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(streak.current) \(SocialStreakText.days(streak.current)) v řadě")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(.white)
                    Text(streakHint(streak))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                VStack(spacing: 0) {
                    Text("\(streak.longest)")
                        .font(.title3.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Theme.gold)
                    Text("REKORD")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .accessibilityElement(children: .combine)
            }
            activityGrid(streak.history)
            milestones(streak.milestones)
            Toggle(isOn: Binding(get: { streakNotifications }, set: { setNotifications($0) })) {
                Label("Upozornění na milníky", systemImage: "bell.badge")
                    .font(.subheadline.weight(.semibold))
            }
            .tint(Theme.brand)
            .disabled(savingNotifications)
        }
        .padding(18)
        .background(card)
    }

    private func streakHint(_ streak: SocialStreakDetails) -> String {
        if streak.current == 0 { return "Dohrajte spolu zápas nebo Daily Duel a série začne." }
        if streak.atRisk { return "Dnes jste ještě nehráli – zahrajte si, ať série nepadne." }
        if let next = streak.next { return "Další milník: \(next) \(SocialStreakText.days(next))." }
        return "Všechny milníky máte!"
    }

    /// Posledních 28 dní: den se společnou hrou svítí.
    private func activityGrid(_ days: [SocialStreakDetails.Day]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 14), spacing: 4) {
            ForEach(days) { day in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(day.count > 0 ? Theme.brand.opacity(min(1, 0.45 + Double(day.count) * 0.2)) : .white.opacity(0.07))
                    .aspectRatio(1, contentMode: .fit)
                    .accessibilityLabel(day.day + (day.count > 0 ? ", hráli jste" : ""))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Společná aktivita za 28 dní")
    }

    private func milestones(_ list: [SocialStreakDetails.Milestone]) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(list) { milestone in
                    VStack(spacing: 3) {
                        Image(systemName: milestone.reached ? "flame.circle.fill" : (milestone.best ? "flame.circle" : "lock.circle"))
                            .font(.system(size: 26))
                            .foregroundStyle(milestone.reached ? Theme.brand : (milestone.best ? Theme.gold : .white.opacity(0.3)))
                            .symbolEffect(.pulse, options: .repeat(2), isActive: milestone.reached)
                        Text("\(milestone.days)")
                            .font(.caption.weight(.heavy).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    .frame(width: 46)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Milník \(milestone.days) \(SocialStreakText.days(milestone.days))"
                                        + (milestone.reached ? ", dosažený" : milestone.best ? ", dosažený dříve" : ", zatím ne"))
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func setNotifications(_ on: Bool) {
        let before = streakNotifications
        streakNotifications = on
        savingNotifications = true
        Task {
            defer { savingNotifications = false }
            do {
                try await SocialAPI(account: DartiqoAccount.shared)?.setStreakNotifications(conversationId, on: on)
            } catch {
                streakNotifications = before
            }
        }
    }

    private func historySection(_ hub: SocialConversationHub) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header("Společné zápasy")
            if history.isEmpty {
                Text("Zatím žádný dohraný online zápas.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))
            }
            LazyVStack(spacing: 8) {
                ForEach(history) { match in
                    HStack(spacing: 12) {
                        Text(match.winner == "me" ? "V" : "P")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(.black)
                            .frame(width: 26, height: 26)
                            .background(match.winner == "me" ? Theme.positive : Theme.negative, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(match.me.sets ?? match.me.legs) : \(match.them.sets ?? match.them.legs)" + (match.forfeit ? " · skreč" : "") + (match.ranked ? " · ranked" : ""))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(match.title)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(SocialBattleFormat.decimal(match.me.average)) / \(SocialBattleFormat.decimal(match.them.average))")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.8))
                            if let date = SocialBattleFormat.date(match.finishedAt) {
                                Text(date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                        }
                    }
                    .padding(12)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityElement(children: .combine)
                    .onAppear {
                        if match.id == history.last?.id { Task { await loadMore() } }
                    }
                }
                if loadingMore { ProgressView().tint(.white) }
            }
        }
        .padding(16)
        .background(card)
    }

    private var emptyHint: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.2.fill")
                .font(.title2)
                .foregroundStyle(Theme.brand)
            Text("Zatím jste spolu nehráli")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Head to Head se plní z dohraných online zápasů. Pošli Dart Battle a začněte.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(card)
    }

    private var skeleton: some View {
        VStack(spacing: 18) {
            ForEach(0..<3, id: \.self) { index in
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.white.opacity(0.06))
                    .frame(height: index == 0 ? 190 : 150)
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityLabel("Načítám Head to Head")
    }

    private func header(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption.weight(.heavy))
            .tracking(1.2)
            .foregroundStyle(.white.opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(LinearGradient(colors: [Color(white: 0.17), Color(white: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }
}

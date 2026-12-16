import SwiftUI

/// League Hub skupiny: liga (stav, tabulka, moje zápasy, rozpis, výsledky), minulé sezóny a členové.
/// Všechno čte ze serveru; akce povoluje server (`actions`), appka jen nabízí, co přišlo.
struct SocialGroupHubView: View {
    let conversationId: String
    /// Skupina se změnila (název, členové): chat si obnoví hlavičku.
    var onGroupChanged: (SocialConversation) -> Void
    /// Odešel jsem ze skupiny.
    var onLeft: () -> Void
    /// Ligový zápas: otevřít online lobby.
    var onPlay: (String) -> Void

    @State private var hub: SocialGroupHub?
    @State private var league: SocialLeague?
    @State private var loading = true
    @State private var error: String?
    @State private var busy: Set<String> = []
    @State private var creating = false
    /// Úprava skupiny (členové, název, fotka).
    @State private var groupEdit: SocialGroupEdit?
    @State private var confirmLeave = false
    @State private var confirmCancel = false
    @State private var scheduling: SocialLeagueFixture?
    @State private var tab: Tab
    @State private var donePulse = 0

    enum Tab: Hashable { case league, members }

    init(conversationId: String, startTab: Tab = .league,
         onGroupChanged: @escaping (SocialConversation) -> Void,
         onLeft: @escaping () -> Void,
         onPlay: @escaping (String) -> Void) {
        self.conversationId = conversationId
        self.onGroupChanged = onGroupChanged
        self.onLeft = onLeft
        self.onPlay = onPlay
        _tab = State(initialValue: startTab)
    }

    private var api: SocialAPI? { SocialAPI() }

    /// Liga je v aplikaci i na serveru zapnutá: jinak je tu jen skupina a členové.
    private var leagues: Bool { SocialFeatures.groupLeague && (hub?.leaguesEnabled ?? true) }

    var body: some View {
        List {
            if leagues {
            Section {
                Picker("Sekce", selection: $tab) {
                    Text("Liga").tag(Tab.league)
                    Text("Členové").tag(Tab.members)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            }
            if loading && hub == nil {
                ProgressView().tint(.white).frame(maxWidth: .infinity).listRowBackground(Color.clear)
            } else if let error, hub == nil {
                hint(error)
            } else if let hub {
                switch leagues ? tab : .members {
                case .league: leagueSections(hub)
                case .members: memberSections(hub.group)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle(leagues ? (hub?.group.title ?? "League Hub") : "Skupina")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .refreshable { await load() }
        .task { await load() }
        .sheet(isPresented: $creating) {
            SocialLeagueCreateSheet(players: hub?.group.memberCount ?? 0) { draft in
                await createLeague(draft)
            }
        }
        .socialGroupEditor(conversationId: conversationId, group: hub?.group, edit: $groupEdit) { conversation in
            onGroupChanged(conversation)
            Task { await load() }
        }
        .sheet(item: $scheduling) { fixture in
            SocialLeagueScheduleSheet(fixture: fixture) { date in
                await schedule(fixture, date)
            }
        }
        .socialConfirm(isPresented: $confirmLeave, icon: "rectangle.portrait.and.arrow.right", title: "Opustit skupinu?",
                       message: "Přestaneš dostávat zprávy skupiny a vypadneš z ligy, která ještě nezačala.", confirm: "Opustit") {
            Task { await leave() }
        }
        .socialConfirm(isPresented: $confirmCancel, icon: "xmark.circle.fill", title: "Zrušit ligu?",
                       message: "Liga skončí bez vyhodnocení a nedohrané zápasy propadnou.", confirm: "Zrušit ligu") {
            if let league { Task { await act(league, .cancel) } }
        }
        .sensoryFeedback(.success, trigger: donePulse)
        .preferredColorScheme(.dark)
    }

    // MARK: Liga

    @ViewBuilder
    private func leagueSections(_ hub: SocialGroupHub) -> some View {
        if let league {
            Section {
                leagueHeader(league)
            }
            if !league.myMatches.isEmpty {
                Section("Moje zápasy") {
                    ForEach(league.myMatches) { fixture in fixtureRow(fixture, mine: true) }
                }
            }
            if !league.table.isEmpty {
                Section("Tabulka") {
                    VStack(spacing: 16) {
                        if league.table.count >= 2, (league.table.first?.played ?? 0) > 0 {
                            SocialLeaguePodium(rows: league.table)
                                .padding(.top, 14)
                        }
                        SocialLeagueTable(rows: league.table)
                    }
                    .padding(.vertical, 6)
                    .listRowBackground(Color.white.opacity(0.05))
                }
            }
            if !league.leaders.isEmpty {
                Section("Nejlepší hráči") {
                    SocialLeagueLeaders(leaders: league.leaders)
                        .padding(.vertical, 6)
                        .listRowBackground(Color.white.opacity(0.05))
                }
            }
            if !league.schedule.isEmpty {
                Section("Rozpis") {
                    ForEach(league.schedule) { round in
                        DisclosureGroup {
                            ForEach(round.matches) { fixture in fixtureRow(fixture, mine: false) }
                        } label: {
                            HStack {
                                Text("\(round.round). kolo").font(.subheadline.weight(.bold))
                                Spacer()
                                Text(SocialLeagueFormat.due(round.dueAt))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        .tint(.white)
                        .listRowBackground(Color.white.opacity(0.05))
                    }
                }
            }
            if !league.results.isEmpty {
                Section("Výsledky") {
                    ForEach(league.results.prefix(20)) { fixture in fixtureRow(fixture, mine: false) }
                }
            }
        } else {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        SocialLeagueMedallion(size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("GROUP LEAGUE")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1.2)
                                .foregroundStyle(Theme.brand)
                            Text("Liga pro celou skupinu")
                                .font(.title3.weight(.heavy))
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        feature("arrow.triangle.2.circlepath", "Každý s každým", "Rozpis kol se vytvoří sám.")
                        feature("list.number", "Živá tabulka", "Body, legy a forma po každém zápase.")
                        feature("checkmark.shield.fill", "Výsledky od serveru", "Zápasy se hrají online, nic se nepíše ručně.")
                        feature("person.2.fill", "Od \(hub.league?.minPlayers ?? 2) hráčů", "Start, jakmile se přihlásí aspoň dva.")
                    }
                    if hub.canCreateLeague {
                        SocialBattleButton(title: "Založit ligu", icon: "plus", prominent: true) { creating = true }
                    } else {
                        Text("Ligu zakládá správce skupiny.")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .padding(.vertical, 6)
                .listRowBackground(Color.white.opacity(0.05))
            }
        }
        let past = hub.seasons.filter { $0.leagueId != league?.leagueId }
        if !past.isEmpty {
            Section("Minulé sezóny") {
                ForEach(past) { season in
                    HStack(spacing: 10) {
                        Image(systemName: season.status == .completed ? "crown.fill" : "xmark.circle")
                            .foregroundStyle(season.status == .completed ? Theme.brand : .white.opacity(0.4))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(season.title) · \(season.season). sezóna")
                                .font(.subheadline.weight(.semibold))
                            Text(season.winner.map { "Vítěz: \($0.displayName)" } ?? season.status.title)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func feature(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.brand)
                .frame(width: 30, height: 30)
                .background(Theme.brand.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline.weight(.bold))
                Text(detail).font(.caption).foregroundStyle(.white.opacity(0.55))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func leagueHeader(_ league: SocialLeague) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SocialLeagueBanner(title: league.title, season: league.season, status: league.status, large: true)
            SocialLeagueRuleChips(league: league)
            switch league.status {
            case .setup:
                SocialLeagueSignupPanel(league: league, maxSlots: 6)
            case .running:
                SocialLeagueProgressPanel(league: league)
            case .completed:
                if let winner = league.winner {
                    SocialLeagueWinnerPanel(winner: winner, subtitle: SocialLeagueFormat.players(league.players.count))
                        .padding(.top, 4)
                }
            case .cancelled:
                EmptyView()
            }
            let actions = league.actions.filter { $0 != .cancel }
            if actions.isEmpty, SocialLeagueFormat.waitingForPlayers(league) {
                SocialLeagueLockedButton(title: "Spustit ligu", reason: "chybí hráči")
            }
            if !actions.isEmpty {
                HStack(spacing: 8) {
                    ForEach(actions, id: \.self) { action in
                        SocialBattleButton(title: SocialLeagueFormat.title(action), icon: SocialLeagueFormat.icon(action),
                                           prominent: action != .decline, busy: busy.contains(league.leagueId)) {
                            Task { await act(league, action) }
                        }
                    }
                }
            }
            if league.actions.contains(.cancel) {
                Button("Zrušit ligu", role: .destructive) { confirmCancel = true }
                    .font(.footnote.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 10)
        .listRowBackground(
            LinearGradient(colors: [Theme.brand.opacity(0.14), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }

    private func fixtureRow(_ fixture: SocialLeagueFixture, mine: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                player(fixture.home, winner: fixture.winner == "home", alignment: .leading)
                Spacer(minLength: 4)
                VStack(spacing: 3) {
                    Text(fixture.score ?? "vs")
                        .font(.system(size: fixture.score == nil ? 12 : 17, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(fixture.score == nil ? .white.opacity(0.5) : .white)
                        .padding(.horizontal, 10)
                        .frame(minWidth: 52, minHeight: 28)
                        .background(fixture.status == .inProgress ? Theme.positive.opacity(0.18) : .white.opacity(0.08), in: Capsule())
                    Text(statusText(fixture))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(fixture.status == .inProgress ? Theme.positive : .white.opacity(0.45))
                        .lineLimit(1)
                }
                .fixedSize()
                Spacer(minLength: 4)
                player(fixture.away, winner: fixture.winner == "away", alignment: .trailing)
            }
            if mine, !fixture.actions.isEmpty {
                HStack(spacing: 8) {
                    ForEach(fixture.actions, id: \.self) { action in
                        SocialBattleButton(title: actionTitle(action), icon: actionIcon(action),
                                           prominent: action != .schedule, busy: busy.contains(fixture.matchId)) {
                            Task { await fixtureAction(fixture, action) }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(Color.white.opacity(fixture.mine ? 0.09 : 0.05))
        .accessibilityElement(children: .contain)
    }

    private func player(_ author: SocialAuthor?, winner: Bool, alignment: HorizontalAlignment) -> some View {
        HStack(spacing: 6) {
            if alignment == .trailing { Spacer(minLength: 0) }
            if alignment == .leading, let author { SocialAvatar(author: author, size: 26) }
            Text(author.map { $0.first.isEmpty ? $0.displayName : $0.first } ?? "Volno")
                .font(.subheadline.weight(winner ? .heavy : .semibold))
                .foregroundStyle(winner ? Theme.brand : .white)
                .lineLimit(1)
            if alignment == .trailing, let author { SocialAvatar(author: author, size: 26) }
            if alignment == .leading { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity)
    }

    private func statusText(_ fixture: SocialLeagueFixture) -> String {
        switch fixture.status {
        case .completed: fixture.forfeit ? "skreč" : "dohráno"
        case .inProgress: "hraje se"
        case .void: "propadlo"
        case .pending:
            if let at = SocialBattleFormat.date(fixture.scheduledAt) {
                SocialBattleFormat.when(at)
            } else {
                SocialLeagueFormat.due(fixture.dueAt)
            }
        }
    }

    private func actionTitle(_ action: SocialLeagueFixture.Action) -> String {
        switch action {
        case .play: "Hrát"
        case .schedule: "Naplánovat"
        case .continue: "Do lobby"
        case .join: "Připojit se"
        }
    }

    private func actionIcon(_ action: SocialLeagueFixture.Action) -> String {
        switch action {
        case .play: "play.fill"
        case .schedule: "calendar"
        case .continue, .join: "arrow.right.circle.fill"
        }
    }

    // MARK: Členové

    @ViewBuilder
    private func memberSections(_ group: SocialGroupInfo) -> some View {
        Section {
            VStack(spacing: 10) {
                SocialGroupAvatar(title: group.title, photo: group.avatar, size: 88)
                    .overlay(alignment: .bottomTrailing) {
                        if group.isAdmin {
                            Button { groupEdit = .photo } label: {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 32, height: 32)
                                    .background(Theme.brand, in: Circle())
                                    .overlay(Circle().strokeBorder(.black, lineWidth: 2.5))
                            }
                            .buttonStyle(.plain)
                            .offset(x: 8, y: 8)
                            .accessibilityLabel(group.avatar == nil ? "Nastavit fotku skupiny" : "Změnit fotku skupiny")
                        }
                    }
                Text(group.title)
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(SocialLeagueFormat.members(group.memberCount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
                if group.isAdmin {
                    HStack(spacing: 10) {
                        headerButton("Přidat", icon: "person.badge.plus", disabled: group.memberCount >= group.maxMembers) { groupEdit = .addMembers }
                        headerButton("Název", icon: "pencil") { groupEdit = .rename }
                        headerButton("Fotka", icon: "photo") { groupEdit = .photo }
                    }
                    .padding(.top, 4)
                    if group.avatar != nil {
                        Button("Odebrat fotku", role: .destructive) { groupEdit = .removePhoto }
                            .font(.footnote.weight(.semibold))
                            .buttonStyle(.plain)
                            .foregroundStyle(Theme.negative)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .listRowBackground(Color.clear)
        }
        Section {
            ForEach(group.members) { member in
                HStack(spacing: 12) {
                    SocialAvatar(author: member.player, size: 40)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(member.me ? "\(member.player.displayName) (ty)" : member.player.displayName)
                            .font(.body.weight(.semibold))
                            .lineLimit(1)
                        Text("@\(member.player.username)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Spacer()
                    if member.role != .member {
                        Text(member.role.title)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(member.role == .owner ? .black : .white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(member.role == .owner ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
                    }
                }
                .listRowBackground(Color.white.opacity(0.05))
                .contextMenu { memberMenu(member, group: group) }
                .swipeActions {
                    if canRemove(member, group: group) {
                        Button("Odebrat", role: .destructive) { Task { await remove(member) } }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("\(group.memberCount) z \(group.maxMembers) členů")
        } footer: {
            if group.isAdmin { Text("Podrž člena pro správu role nebo ho odeber tažením doleva.") }
        }
        Section {
            Button(role: .destructive) { confirmLeave = true } label: {
                Label("Opustit skupinu", systemImage: "rectangle.portrait.and.arrow.right")
            }
        }
        .listRowBackground(Color.white.opacity(0.05))
    }

    @ViewBuilder
    private func memberMenu(_ member: SocialGroupInfo.Member, group: SocialGroupInfo) -> some View {
        if group.role == .owner, !member.me, member.role != .owner {
            Button(member.role == .admin ? "Odebrat správce" : "Udělat správcem", systemImage: "star") {
                Task { await setAdmin(member, admin: member.role != .admin) }
            }
        }
        if canRemove(member, group: group) {
            Button("Odebrat ze skupiny", systemImage: "person.badge.minus", role: .destructive) {
                Task { await remove(member) }
            }
        }
    }

    /// Stejné pravidlo jako server: zakladatele nikdo, správce jen zakladatel.
    private func canRemove(_ member: SocialGroupInfo.Member, group: SocialGroupInfo) -> Bool {
        guard !member.me, member.role != .owner, group.isAdmin else { return false }
        return member.role == .member || group.role == .owner
    }

    /// Tlačítko úprav pod fotkou skupiny (Přidat, Název, Fotka).
    private func headerButton(_ title: String, icon: String, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white.opacity(0.6))
            .listRowBackground(Color.clear)
    }

    // MARK: Akce

    private func load() async {
        guard let api else { return }
        defer { loading = false }
        do {
            let next = try await api.groupHub(conversationId)
            hub = next
            if let current = next.league {
                // Hub nese souhrn; tabulka, rozpis a zápasy jsou v detailu ligy.
                league = (try? await api.league(current.leagueId)) ?? current
            } else {
                league = nil
            }
            error = nil
        } catch {
            self.error = (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func perform(_ key: String, _ work: () async throws -> Void) async {
        guard !busy.contains(key) else { return }
        busy.insert(key)
        defer { busy.remove(key) }
        do {
            try await work()
            error = nil
        } catch {
            self.error = (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func act(_ league: SocialLeague, _ action: SocialLeague.Action) async {
        guard let api else { return }
        await perform(league.leagueId) {
            let key = action == .newSeason ? UUID().uuidString : nil
            _ = try await api.leagueAction(league.leagueId, action, clientKey: key)
            donePulse += 1
        }
        await load()
    }

    private func createLeague(_ draft: SocialLeagueDraft) async -> String? {
        guard let api else { return "Nejsi přihlášený." }
        do {
            _ = try await api.createLeague(group: conversationId, draft: draft, clientKey: UUID().uuidString)
            donePulse += 1
            await load()
            return nil
        } catch {
            return (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func fixtureAction(_ fixture: SocialLeagueFixture, _ action: SocialLeagueFixture.Action) async {
        guard let api else { return }
        if action == .schedule {
            scheduling = fixture
            return
        }
        await perform(fixture.matchId) {
            let match = try await api.leagueMatch(fixture.matchId, join: action == .join || action == .continue)
            onPlay(match.id)
        }
        await load()
    }

    private func schedule(_ fixture: SocialLeagueFixture, _ date: Date?) async -> String? {
        guard let api else { return "Nejsi přihlášený." }
        do {
            try await api.scheduleLeagueMatch(fixture.matchId, at: date)
            await load()
            return nil
        } catch {
            return (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func remove(_ member: SocialGroupInfo.Member) async {
        guard let api else { return }
        await perform(member.id) {
            onGroupChanged(try await api.removeGroupMember(conversationId, publicId: member.id))
        }
        await load()
    }

    private func setAdmin(_ member: SocialGroupInfo.Member, admin: Bool) async {
        guard let api else { return }
        await perform(member.id) {
            onGroupChanged(try await api.setGroupRole(conversationId, publicId: member.id, admin: admin))
        }
        await load()
    }

    private func leave() async {
        guard let api else { return }
        await perform("leave") {
            try await api.leaveGroup(conversationId)
            onLeft()
        }
    }
}

// MARK: - Nová liga

/// Nastavení ligy: název, herní režim, formát (jednou / dvakrát), body a délka kola.
struct SocialLeagueCreateSheet: View {
    let players: Int
    var onCreate: (SocialLeagueDraft) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var draft = SocialLeagueDraft()
    @State private var sending = false
    @State private var error: String?

    private static let scores = [301, 501, 701]

    var body: some View {
        NavigationStack {
            Form {
                Section("Název") {
                    TextField("Název ligy", text: $draft.title)
                        .onChange(of: draft.title) { _, new in
                            if new.count > 60 { draft.title = String(new.prefix(60)) }
                        }
                }
                Section {
                    Picker("Start", selection: $draft.rules.startingScore) {
                        ForEach(Self.scores, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Zavření", selection: Binding(get: { OutRule(rawValue: draft.rules.outRule) ?? .double }, set: { draft.rules.outRule = $0.rawValue })) {
                        ForEach(OutRule.allCases) { Text($0.title).tag($0) }
                    }
                    Stepper("Legy k výhře: \(draft.rules.legsToWin)", value: $draft.rules.legsToWin, in: 1...11)
                } header: {
                    Text("Herní režim")
                } footer: {
                    Text(draft.rules.summary)
                }
                Section {
                    Picker("Rozpis", selection: $draft.rounds) {
                        Text("Každý s každým").tag(1)
                        Text("Dvakrát").tag(2)
                    }
                    .pickerStyle(.segmented)
                    Stepper("Body za výhru: \(draft.pointsWin)", value: $draft.pointsWin, in: 1...5)
                        .onChange(of: draft.pointsWin) { _, win in draft.pointsLoss = min(draft.pointsLoss, win - 1) }
                    Stepper("Body za prohru: \(draft.pointsLoss)", value: $draft.pointsLoss, in: 0...max(0, draft.pointsWin - 1))
                    Stepper("Kolo trvá \(draft.roundDays) \(draft.roundDays == 1 ? "den" : (2...4).contains(draft.roundDays) ? "dny" : "dní")",
                            value: $draft.roundDays, in: 1...30)
                } header: {
                    Text("Liga")
                } footer: {
                    Text(footer)
                }
                Section {
                    Button { create() } label: {
                        HStack {
                            Spacer()
                            if sending { ProgressView().tint(.black) } else { Label("Založit a pozvat skupinu", systemImage: "trophy.fill").font(.headline) }
                            Spacer()
                        }
                        .foregroundStyle(.black)
                        .frame(minHeight: 44)
                    }
                    .listRowBackground(Theme.brand)
                    .disabled(sending || draft.title.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: {
                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.red)
                            .textCase(nil)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.06))
            .navigationTitle("Nová liga")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
    }

    /// Kolik kol a zápasů vyjde, když se přihlásí celá skupina.
    private var footer: String {
        let n = max(2, players)
        let rounds = (n % 2 == 0 ? n - 1 : n) * draft.rounds
        let matches = n * (n - 1) / 2 * draft.rounds
        return "Pozvánku dostanou všichni členové. Když se přihlásí všech \(n): \(rounds) kol, \(matches) zápasů, zhruba \(rounds * draft.roundDays) dní. Rozpis vznikne po spuštění."
    }

    private func create() {
        guard !sending else { return }
        sending = true
        error = nil
        Task {
            let failure = await onCreate(draft)
            sending = false
            if let failure { error = failure } else { dismiss() }
        }
    }
}

// MARK: - Naplánování zápasu

struct SocialLeagueScheduleSheet: View {
    let fixture: SocialLeagueFixture
    var onSave: (Date?) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now.addingTimeInterval(3600)
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Začátek", selection: $date, in: Date.now.addingTimeInterval(300)...limit)
                } footer: {
                    Text("Zápas je potřeba odehrát \(SocialLeagueFormat.due(fixture.dueAt)). Soupeř dostane upozornění.")
                }
                if let error {
                    Section { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red) }
                }
                Section {
                    Button("Uložit termín") { save(date) }.disabled(saving)
                    if fixture.scheduledAt != nil {
                        Button("Zrušit termín", role: .destructive) { save(nil) }.disabled(saving)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.06))
            .navigationTitle("Naplánovat zápas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Zavřít", systemImage: "xmark") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
        .presentationBackground(Color(white: 0.06))
    }

    private var limit: Date {
        let due = SocialBattleFormat.date(fixture.dueAt) ?? Date.now.addingTimeInterval(7 * 86400)
        return max(due, Date.now.addingTimeInterval(600))
    }

    private func save(_ value: Date?) {
        saving = true
        Task {
            let failure = await onSave(value)
            saving = false
            if let failure { error = failure } else { dismiss() }
        }
    }
}

// MARK: - Výběr přátel (nová skupina, přidání členů)

/// Výběr více přátel. Do skupiny jde přidat jen přátele (hlídá i server).
struct SocialFriendPickerSheet: View {
    let title: String
    let confirm: String
    var excluded: Set<String> = []
    var limit = 31
    /// Nová skupina: pole pro název.
    var askTitle = false
    var onDone: ([SocialAuthor]) async -> String?
    /// Nová skupina: název předaný spolu s výběrem.
    var onDoneWithTitle: ((String, [SocialAuthor]) async -> String?)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var friends: [SocialAuthor] = []
    @State private var loaded = false
    @State private var picked: [SocialAuthor] = []
    @State private var query = ""
    @State private var groupTitle = ""
    @State private var sending = false
    @State private var error: String?

    private var filtered: [SocialAuthor] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return friends }
        return friends.filter { $0.displayName.lowercased().contains(q) || $0.username.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                if askTitle {
                    Section("Název skupiny") {
                        TextField("Např. Úterní šipky", text: $groupTitle)
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                }
                if let error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }
                Section {
                    if !loaded {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).listRowBackground(Color.clear)
                    } else if friends.isEmpty {
                        Text("Do skupiny jde přidat jen přátele. Zatím tu nikdo není.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.6))
                            .listRowBackground(Color.clear)
                    } else {
                        ForEach(filtered, id: \.publicId) { friend in row(friend) }
                    }
                } header: {
                    Text(picked.isEmpty ? "Přátelé" : "Vybráno \(picked.count)")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.07).ignoresSafeArea())
            .searchable(text: $query, prompt: "Hledat přítele")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if sending {
                        ProgressView()
                    } else {
                        Button(confirm) { done() }
                            .disabled(picked.isEmpty || (askTitle && groupTitle.trimmingCharacters(in: .whitespaces).isEmpty))
                    }
                }
            }
            .task { await load() }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.selection, trigger: picked.count)
    }

    private func row(_ friend: SocialAuthor) -> some View {
        let selected = picked.contains(friend)
        return Button {
            if selected {
                picked.removeAll { $0 == friend }
            } else if picked.count < limit {
                picked.append(friend)
            }
        } label: {
            HStack(spacing: 12) {
                SocialAvatar(author: friend, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(friend.displayName).font(.body.weight(.semibold)).foregroundStyle(.white)
                    Text("@\(friend.username)").font(.caption).foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Theme.brand : .white.opacity(0.3))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.white.opacity(0.05))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func load() async {
        defer { loaded = true }
        guard let api = DartiqoAccount.shared.api, let book = try? await api.friendBook() else { return }
        friends = book.friends.compactMap { link -> SocialAuthor? in
            guard let id = link.user.publicId, !excluded.contains(id), !SafetyCenter.shared.isBlocked(id) else { return nil }
            return SocialAuthor(publicId: id, username: link.user.username, first: link.user.first, last: link.user.last, photo: link.user.photo)
        }
        .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    private func done() {
        guard !sending else { return }
        sending = true
        error = nil
        Task {
            let failure: String?
            if let onDoneWithTitle {
                failure = await onDoneWithTitle(groupTitle.trimmingCharacters(in: .whitespacesAndNewlines), picked)
            } else {
                failure = await onDone(picked)
            }
            sending = false
            if let failure { error = failure } else { dismiss() }
        }
    }
}

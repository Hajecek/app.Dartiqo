import SwiftUI

/// Detail turnaje: informace, prize money, tabulky (skupiny / liga) a zápasy po kolech.
struct CareerTournamentView: View {
    let tournamentID: Int
    @EnvironmentObject private var store: CareerStore
    @State private var detail: CareerTournamentDetail?
    @State private var roundID: Int?
    @State private var error: String?

    var body: some View {
        List {
            if let d = detail {
                header(d)
                info(d)
                if let q = d.qualification { qualification(q, scheduled: d.tournament.status == "scheduled") }
                prizeMoney(d)
                if let standings = d.standings { standingsSection(standings) }
                matches(d)
                source(d)
            } else if let error {
                ContentUnavailableView("Turnaj se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(detail?.tournament.name ?? "Turnaj")
        .navigationBarTitleDisplayMode(.inline)
        .overlay { if detail == nil && error == nil { ProgressView() } }
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    // MARK: Hlavička a informace

    private func header(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        return Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Label(CareerText.tier(t.tier), systemImage: CareerText.tierSymbol(t.tier))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CareerText.tierColor(t.tier))
                    Spacer()
                    Text(statusLabel(t.status))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(t.status == "in_progress" ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(.quaternary), in: Capsule())
                        .foregroundStyle(t.status == "in_progress" ? Theme.onAccent : .primary)
                }
                Text(t.name).font(.title2.weight(.bold))
                Text(verbatim: CareerText.range(t.startDate, t.endDate) + " " + String(t.startDate.prefix(4)) + ((t.dateSimulated ?? false) ? " (odhadnutý termín)" : ""))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let place = [t.venue, t.city].compactMap({ $0 }).joined(separator: ", ").nilIfEmpty {
                    Label(place, systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            if let w = t.winner {
                NavigationLink(value: CareerRoute.player(w.id)) {
                    HStack(spacing: 12) {
                        w.avatar(size: 42)
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.onAccent)
                                    .padding(4)
                                    .background(Theme.accentFill, in: Circle())
                                    .offset(x: 4, y: 4)
                            }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Vítěz").font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: "\(CareerText.flag(w.country)) \(w.isMe ? "Ty" : w.name)").font(.headline)
                        }
                    }
                }
            }
        }
    }

    private func info(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        return Section {
            if let n = t.entrants ?? t.fieldSize { LabeledContent("Pole", value: "\(n) hráčů") }
            LabeledContent("Formát", value: formatLabel(d))
            LabeledContent("Účast", value: requirement(t.entryRequirement))
            LabeledContent("Do žebříčků") {
                Text((t.rankingSystems ?? []).isEmpty ? "Ne" : (t.rankingSystems ?? []).map(CareerText.system).joined(separator: ", "))
                    .multilineTextAlignment(.trailing)
            }
            if let entry = t.userEntry {
                LabeledContent("Tvoje účast", value: ["registered": "Přihlášen", "declined": "Vynecháno", "withdrawn": "Odstoupil"][entry] ?? entry)
            }
        }
    }

    // MARK: Kvalifikace

    private func qualification(_ q: CareerTournamentDetail.Qualification, scheduled: Bool) -> some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(q.qualified ? (scheduled ? "Teď bys postoupil" : "Kvalifikoval ses") : (scheduled ? "Teď bys nepostoupil" : "Nekvalifikoval ses"))
                        .font(.headline)
                    if let via = q.via { Text(via).font(.caption).foregroundStyle(.secondary) }
                }
            } icon: {
                Image(systemName: q.qualified ? "checkmark.seal.fill" : "xmark.seal")
                    .foregroundStyle(q.qualified ? Theme.positive : .secondary)
            }
            ForEach(q.paths.filter { $0.system != nil }, id: \.self) { path in
                VStack(alignment: .leading, spacing: 3) {
                    Text(path.label).font(.subheadline)
                    Text(pathLine(path))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Kvalifikace · pole \(q.fieldSize) hráčů")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if scheduled { Text("Počítá se podle žebříčků k dnešnímu dni. Rozhoduje stav v den startu turnaje.") }
                if let notes = q.notes { Text(notes) }
            }
        }
    }

    private func pathLine(_ p: CareerTournamentDetail.Qualification.Path) -> String {
        let mine = p.position.map { "Jsi \($0). (\(CareerText.money(p.amount ?? 0)))" } ?? "V žebříčku zatím nejsi"
        guard let last = p.lastPosition else { return mine + " · touto cestou zatím nikdo nepostupuje" }
        return mine + " · postupuje se do \(last). místa"
    }

    // MARK: Prize money

    @ViewBuilder
    private func prizeMoney(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        let prizes = (t.prizeMoney?.values ?? [:]).sorted { order($0.key) < order($1.key) }
        if !prizes.isEmpty || t.prizeFund != nil {
            let mine = userResult(d)
            Section {
                if let fund = t.prizeFund {
                    LabeledContent("Celkový fond") {
                        Text(CareerText.money(fund)).font(.headline).monospacedDigit().foregroundStyle(.primary)
                    }
                }
                ForEach(prizes, id: \.key) { key, amount in
                    HStack {
                        Text(CareerText.result(key))
                        if key == mine {
                            Text("Ty")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.accentFill, in: Capsule())
                                .foregroundStyle(Theme.onAccent)
                        }
                        Spacer()
                        Text(amount.map { CareerText.money($0) } ?? "neuvedeno")
                            .monospacedDigit()
                            .foregroundStyle(amount == nil ? .secondary : .primary)
                    }
                    .fontWeight(key == mine ? .semibold : .regular)
                    .listRowBackground(key == mine ? Theme.accentFill.opacity(0.18) : nil)
                }
            } header: {
                Text("Prize money")
            } footer: {
                if t.prizeSimulated {
                    Text("Částky nejsou zveřejněné, hra je odhadla.")
                } else if prizes.contains(where: { $0.key == "night_winner_bonus" }) {
                    Text("Bonus se vyplácí za každý vyhraný večer navíc k umístění.")
                }
            }
        }
    }

    private func order(_ key: String) -> Int { CareerText.resultOrder.firstIndex(of: key) ?? 999 }

    /// Výsledek uživatele: vítěz finále, jinak kolo, ve kterém prohrál (u skupin/ligy podle tabulky).
    private func userResult(_ d: CareerTournamentDetail) -> String? {
        let knockout = d.rounds.filter { $0.stage == nil || $0.stage == "knockout" || $0.stage == "playoff" }
        for round in knockout.reversed() {
            guard let m = round.matches.first(where: { $0.isUser && $0.isPlayed }), let winner = m.winnerId else { continue }
            let meWon = (m.p1?.isMe == true && m.p1?.id == winner) || (m.p2?.isMe == true && m.p2?.id == winner)
            if meWon { return round.resultKey == "runner_up" ? "winner" : nil }
            return round.resultKey
        }
        if let standings = d.standings, d.tournament.status == "completed" {
            for table in standings.tables {
                if let row = table.rows.first(where: { $0.player?.isMe == true }), !row.advances {
                    if standings.type == "groups" { return row.position == 3 ? "group_second" : (row.position == 4 ? "group_third" : nil) }
                    return ["fifth", "sixth", "seventh", "eighth"][safe: row.position - 5]
                }
            }
        }
        return nil
    }

    // MARK: Tabulky

    @ViewBuilder
    private func standingsSection(_ s: CareerTournamentDetail.Standings) -> some View {
        let league = s.type == "league"
        ForEach(s.tables, id: \.label) { table in
            Section {
                ForEach(table.rows) { row in
                    Group {
                        if let p = row.player {
                            NavigationLink(value: CareerRoute.player(p.id)) { standingRow(row, league: league) }
                        } else {
                            standingRow(row, league: league)
                        }
                    }
                    .listRowBackground(row.player?.isMe == true ? Theme.accentFill.opacity(0.18) : nil)
                }
            } header: {
                HStack {
                    Text(league ? "Ligová tabulka" : table.label)
                    Spacer()
                    Text(league ? "večery · legy · body" : "V · legy · body").textCase(nil)
                }
            } footer: {
                if league {
                    Text("Body za večer: vítěz 5, finalista 3, semifinalisté 2. Čtyři nejlepší hrají play-off.")
                } else if table.label == s.tables.last?.label {
                    Text("2 body za výhru, pak rozdíl legů. Dva nejlepší postupují do osmifinále.")
                }
            }
        }
    }

    private func standingRow(_ row: CareerTournamentDetail.StandingRow, league: Bool) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: "\(row.position)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(row.advances ? Theme.accent : .secondary)
                .frame(width: 22, alignment: .trailing)
            CareerAvatar(name: row.player?.name ?? "", photo: row.player?.photo, isUser: row.player?.isMe ?? false, size: 26)
            Text(row.player.map { $0.isMe ? "\($0.name) (ty)" : $0.name } ?? "–")
                .font(.subheadline)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(verbatim: league ? "\(row.nightsWon ?? 0)" : "\(row.won)")
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 22, alignment: .trailing)
            Text(verbatim: "\(row.legsFor):\(row.legsAgainst)")
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)
            Text(verbatim: "\(row.points)")
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .frame(width: 26, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Zápasy

    @ViewBuilder
    private func matches(_ d: CareerTournamentDetail) -> some View {
        let rounds = d.rounds.filter { !$0.matches.isEmpty }
        if !rounds.isEmpty {
            let selected = rounds.first { $0.id == roundID } ?? defaultRound(rounds)
            Section {
                Picker("Kolo", selection: Binding(get: { selected.id }, set: { roundID = $0 })) {
                    ForEach(rounds) { r in Text(r.name).tag(r.id) }
                }
                .pickerStyle(.menu)
                ForEach(selected.matches.filter { $0.status != "bye" }) { m in
                    CareerMatchRow(match: m)
                }
            } header: {
                Text("Zápasy")
            } footer: {
                Text(verbatim: "\(CareerText.date(selected.date)) · " + (selected.setsToWin > 1 ? "na \(selected.setsToWin) vítězné sety" : "na \(selected.legsToWin) vítězných legů"))
            }
        } else if d.tournament.status == "scheduled" {
            Section("Zápasy") {
                Text("Los proběhne v den startu turnaje.").foregroundStyle(.secondary)
            }
        }
    }

    /// Kolo s tvým zápasem, jinak poslední rozehrané.
    private func defaultRound(_ rounds: [CareerTournamentDetail.Round]) -> CareerTournamentDetail.Round {
        rounds.last { r in r.matches.contains { $0.isUser } } ?? rounds.last { $0.status != "scheduled" } ?? rounds[0]
    }

    @ViewBuilder
    private func source(_ d: CareerTournamentDetail) -> some View {
        Section {
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if d.tournament.isSimulated { Text("Turnaj vygenerovala hra, nejde o oficiální turnaj PDC.") }
                if let ref = d.reference, let name = ref.sourceName { Text("Zdroj: \(name).") }
            }
        }
    }

    // MARK: Pomocné

    private func formatLabel(_ d: CareerTournamentDetail) -> String {
        switch d.structure {
        case "groups": "Skupiny a vyřazovací pavouk"
        case "league": "Liga večerů a play-off"
        default: "Vyřazovací pavouk"
        }
    }

    private func requirement(_ key: String?) -> String {
        ["tour_card": "S Tour Card", "no_tour_card": "Bez Tour Card", "invitation": "Kvalifikace z žebříčků", "open": "Otevřený"][key ?? ""] ?? "–"
    }

    private func statusLabel(_ s: String) -> String {
        ["scheduled": "Naplánováno", "in_progress": "Probíhá", "completed": "Odehráno", "cancelled": "Zrušeno"][s] ?? s
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            detail = try await api.tournament(store.careerID, tournament: tournamentID)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// Zápas ve dvou řádcích: vítěz tučně, tvoje jméno zvýrazněné.
struct CareerMatchRow: View {
    let match: CareerTournamentDetail.Match

    var body: some View {
        VStack(spacing: 6) {
            line(match.p1, score: match.score[safe: 0], average: match.averages[safe: 0] ?? nil)
            line(match.p2, score: match.score[safe: 1], average: match.averages[safe: 1] ?? nil)
        }
        .padding(.vertical, 2)
        .listRowBackground(match.isUser ? Theme.accentFill.opacity(0.14) : nil)
        .accessibilityElement(children: .combine)
    }

    private func line(_ p: CareerPlayerRef?, score: Int?, average: Double?) -> some View {
        let won = p != nil && p?.id == match.winnerId
        return HStack(spacing: 8) {
            if let p { p.avatar(size: 24) } else { Circle().fill(.quaternary).frame(width: 24, height: 24) }
            Text(p.map { $0.isMe ? "Ty" : $0.name } ?? "čeká se")
                .font(.subheadline.weight(won ? .semibold : .regular))
                .foregroundStyle(p == nil ? .secondary : (won || !match.isPlayed ? .primary : .secondary))
                .lineLimit(1)
            Spacer(minLength: 4)
            if let average, match.isPlayed {
                Text(String(format: "%.1f", average)).font(.caption).monospacedDigit().foregroundStyle(.tertiary)
            }
            if match.isPlayed {
                Text(match.status == "walkover" ? (won ? "W" : "–") : "\(score ?? 0)")
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(won ? Theme.accent : .secondary)
                    .frame(minWidth: 20, alignment: .trailing)
            }
        }
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

fileprivate extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

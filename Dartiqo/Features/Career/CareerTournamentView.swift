import SwiftUI

/// Detail turnaje: hlavička, tvoje cesta, pavouk, tabulky a zápasy. Informace a prize money jsou v liště.
struct CareerTournamentView: View {
    let tournamentID: Int
    @EnvironmentObject private var store: CareerStore
    @State private var detail: CareerTournamentDetail?
    @State private var roundID: Int?
    @State private var error: String?
    @State private var sheet: TournamentSheet?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let d = detail {
                    hero(d)
                    if let w = d.tournament.winner { winnerCard(w) }
                    yourPath(d)
                    if let bracket = CareerBracket(d) { bracketCard(d, bracket) }
                    if let standings = d.standings { standingsCards(standings) }
                    matches(d)
                } else if let error {
                    ContentUnavailableView("Turnaj se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                        .padding(.top, 80)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth()
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Color.black)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let d = detail {
                if !(d.tournament.prizeMoney?.values ?? [:]).isEmpty || d.tournament.prizeFund != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { sheet = .prize } label: {
                            CareerToolbarIcon(symbol: "sterlingsign.circle", badge: nil, tint: Theme.brand)
                        }
                        .accessibilityLabel("Prize money")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sheet = .info } label: {
                        CareerToolbarIcon(symbol: "info.circle", badge: nil, tint: .white)
                    }
                    .accessibilityLabel("Informace o turnaji")
                }
            }
        }
        .steadySheet(item: $sheet) { which in
            if let d = detail {
                NavigationStack { CareerTournamentInfoSheet(detail: d, kind: which) }
                    .presentationDetents([.medium, .large])
            }
        }
        .overlay { if detail == nil && error == nil { ProgressView() } }
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    // MARK: Hlavička

    private func hero(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        let color = CareerText.tierColor(t.tier)
        let place = [t.venue, t.city].compactMap { $0 }.joined(separator: ", ")
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: CareerText.tierSymbol(t.tier))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
                Text(CareerText.tier(t.tier).uppercased())
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                Text(statusLabel(t.status))
                    .font(.caption.weight(.heavy))
                    .textCase(.uppercase)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(t.status == "in_progress" ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)), in: Capsule())
                    .foregroundStyle(t.status == "in_progress" ? Theme.onAccent : .white.opacity(0.8))
            }
            Text(t.name)
                .font(.system(size: 34, weight: .black).width(.expanded))
                .kerning(-1)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            VStack(alignment: .leading, spacing: 4) {
                Label(CareerText.range(t.startDate, t.endDate) + " " + String(t.startDate.prefix(4)), systemImage: "calendar")
                if !place.isEmpty { Label(place, systemImage: "mappin.and.ellipse") }
            }
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.6))
            HStack(spacing: 8) {
                if let n = t.entrants ?? t.fieldSize { stat("\(n)", "hráčů") }
                if let top = t.prizeMoney?.values["winner"] ?? nil {
                    Button { sheet = .prize } label: { stat(CareerText.compactMoney(top), "pro vítěze") }.buttonStyle(.plain)
                } else if let fund = t.prizeFund {
                    Button { sheet = .prize } label: { stat(CareerText.compactMoney(fund), "fond") }.buttonStyle(.plain)
                }
                stat(shortFormat(d), "formát")
            }
            .padding(.top, 4)
            if !t.defenses.isEmpty { defenceCard(t) }
        }
        .padding(.top, 4)
    }

    // MARK: Obhajoba

    /// Obhajoba u turnaje: v každém žebříčku kolik a za co hráč obhajuje. Před turnajem co potřebuje na udržení
    /// a kam spadne bez výhry, po turnaji kolik získal a čistý pohyb.
    private func defenceCard(_ t: CareerTournamentDetail.Tournament) -> some View {
        let done = t.status == "completed"
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text(done ? "OBHAJOBA · VÝSLEDEK" : "OBHAJOBA")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.55))
            }
            ForEach(Array(t.defenses.enumerated()), id: \.element.id) { index, defense in
                if index > 0 { Rectangle().fill(.white.opacity(0.08)).frame(height: 0.5) }
                defenceRow(defense, prizes: t.prizeMoney?.values ?? [:], done: done)
            }
            Text(done
                ? "Peníze z minulého ročníku po turnaji odpadly a nahradilo je, co jsi získal teď."
                : "Do konce turnaje se počítají staré peníze (podle nich je i nasazení). Po skončení se odečtou a přičte se, co vyhraješ.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func defenceRow(_ defense: CareerDefense, prizes: [String: Double?], done: Bool) -> some View {
        let d = defense.value
        let tint = RankingGoal.color(defense.ranking.code)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(defense.ranking.rawValue.uppercased())
                        .font(.system(size: 11, weight: .heavy))
                        .kerning(0.8)
                        .foregroundStyle(tint)
                    Text(verbatim: CareerText.defendingSource(d))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer(minLength: 8)
                Text(verbatim: CareerText.money(d.amount))
                    .font(.title2.weight(.black))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            if done, let earned = d.earned, let net = d.net {
                DefenceBar(defended: d.amount, earned: earned, tint: tint)
                HStack {
                    Text(verbatim: "Získal jsi " + CareerText.money(earned))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Text(verbatim: net == 0 ? "±0" : (net > 0 ? "+" : "") + CareerText.money(net))
                        .font(.subheadline.weight(.heavy))
                        .monospacedDigit()
                        .foregroundStyle(net > 0 ? Color.green : net < 0 ? Color.red : .white.opacity(0.7))
                }
                .font(.subheadline)
            } else if !done {
                VStack(alignment: .leading, spacing: 6) {
                    if let goal = CareerText.breakEven(d.amount, prizes: prizes) {
                        defenceFact("target", "Na udržení potřebuješ aspoň", CareerText.result(goal.result))
                    } else if !prizes.isEmpty {
                        defenceFact("target", "Celou částku nepokryje ani výhra", nil)
                    }
                    if let p = d.projection, let now = p.positionNow {
                        defenceFact("arrow.down.right", "Když nic nezískáš",
                                    p.positionAfter == now ? "#\(now), beze změny" : "#\(now) → " + (p.positionAfter.map { "#\($0)" } ?? "mimo žebříček"),
                                    alert: (p.positionAfter ?? .max) > now)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func defenceFact(_ symbol: String, _ text: String, _ value: String?, alert: Bool = false) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 18)
            Text(verbatim: text)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 6)
            if let value {
                Text(verbatim: value)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(alert ? Color.red : .white)
            }
        }
        .font(.subheadline)
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func winnerCard(_ w: CareerPlayerRef) -> some View {
        NavigationLink(value: CareerRoute.player(w.id)) {
            HStack(spacing: 14) {
                w.avatar(size: 52)
                    .overlay { Circle().strokeBorder(Theme.brand, lineWidth: 2) }
                VStack(alignment: .leading, spacing: 2) {
                    Text("VÍTĚZ")
                        .font(.system(size: 12, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.42))
                    Text(verbatim: "\(w.isMe ? "Ty" : w.name) \(CareerText.flag(w.country))")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "trophy.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.brand)
            }
            .padding(16)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: Tvoje cesta

    @ViewBuilder
    private func yourPath(_ d: CareerTournamentDetail) -> some View {
        let mine = d.rounds.flatMap { r in r.matches.filter { $0.isUser && $0.status != "bye" }.map { (r, $0) } }
        let result = d.userResult
        let entry = d.tournament.userEntry
        if !mine.isEmpty || entry != nil || d.qualification != nil {
            card(title: "Tvoje cesta", symbol: "figure.walk") {
                VStack(alignment: .leading, spacing: 12) {
                    if !mine.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(Array(mine.enumerated()), id: \.element.1.id) { index, item in
                                pathRow(round: item.0, match: item.1)
                                if index < mine.count - 1 { Divider().overlay(.white.opacity(0.08)) }
                            }
                        }
                    }
                    if let result, d.tournament.status != "scheduled" {
                        let prize = (d.tournament.prizeMoney?.values[result] ?? nil)
                        HStack(spacing: 10) {
                            Image(systemName: result == "winner" ? "trophy.fill" : "flag.checkered")
                                .foregroundStyle(result == "winner" ? Theme.brand : .white.opacity(0.6))
                            Text(CareerText.result(result))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            if let prize {
                                Text(CareerText.money(prize))
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.positive)
                            }
                        }
                        .padding(12)
                        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else if mine.isEmpty {
                        HStack(spacing: 10) {
                            Image(systemName: statusSymbol(d))
                                .foregroundStyle(statusTint(d))
                            Text(statusText(d))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.75))
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }

    private func pathRow(round: CareerTournamentDetail.Round, match m: CareerTournamentDetail.Match) -> some View {
        let me = m.p1?.isMe == true ? m.p1 : m.p2
        let opponent = m.p1?.isMe == true ? m.p2 : m.p1
        let myScore = m.p1?.isMe == true ? m.score[safe: 0] : m.score[safe: 1]
        let theirScore = m.p1?.isMe == true ? m.score[safe: 1] : m.score[safe: 0]
        let won = m.isPlayed && me?.id == m.winnerId
        return HStack(spacing: 12) {
            if let opponent { opponent.avatar(size: 36) } else {
                Circle().fill(.white.opacity(0.08)).frame(width: 36, height: 36)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(round.name)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
                Text(opponent.map { "vs \($0.name)" } ?? "Soupeř se určí")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if m.isPlayed {
                Text(m.status == "walkover" ? (won ? "W/O" : "SKREČ") : "\(myScore ?? 0):\(theirScore ?? 0)")
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(won ? Theme.positive : .red)
            } else {
                Text(m.status == "in_progress" ? "ŽIVĚ" : CareerText.date(round.date, year: false))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(m.status == "in_progress" ? Theme.onAccent : .white.opacity(0.7))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(m.status == "in_progress" ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.08)), in: Capsule())
            }
        }
        .padding(.vertical, 9)
    }

    private func statusText(_ d: CareerTournamentDetail) -> String {
        switch d.tournament.userEntry {
        case "registered": return d.tournament.status == "scheduled" ? "Jsi přihlášený. Los proběhne v den startu." : "Jsi přihlášený."
        case "declined": return "Turnaj jsi vynechal."
        case "withdrawn": return "Z turnaje jsi odstoupil."
        default:
            guard let q = d.qualification else { return "Na tento turnaj nejsi přihlášený." }
            let scheduled = d.tournament.status == "scheduled"
            return q.qualified ? (scheduled ? "Teď bys postoupil." : "Kvalifikoval ses.") : (scheduled ? "Teď bys nepostoupil." : "Nekvalifikoval ses.")
        }
    }

    private func statusSymbol(_ d: CareerTournamentDetail) -> String {
        switch d.tournament.userEntry {
        case "registered": "checkmark.circle.fill"
        case "declined", "withdrawn": "minus.circle"
        default: d.qualification?.qualified == true ? "checkmark.seal.fill" : "xmark.seal"
        }
    }

    private func statusTint(_ d: CareerTournamentDetail) -> Color {
        d.tournament.userEntry == "registered" || (d.tournament.userEntry == nil && d.qualification?.qualified == true) ? Theme.positive : .white.opacity(0.5)
    }

    // MARK: Pavouk

    /// Vstup do pavouka: kolo, ve kterém turnaj je, a tvůj zápas v něm.
    private func bracketCard(_ d: CareerTournamentDetail, _ bracket: CareerBracket) -> some View {
        let column = bracket.columns[bracket.startColumn]
        let mine = column.matches.compactMap { $0 }.first { $0.isUser }
        let opponent = mine.flatMap { m in m.p1?.isMe == true ? m.p2 : m.p1 }
        return NavigationLink {
            CareerBracketView(tournamentID: tournamentID, detail: d)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 50, height: 50)
                    .background(Theme.brand, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Pavouk")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text(opponent.map { "Tvůj zápas: vs \($0.name)" } ?? "\(column.round.name) · \(bracket.columns.count) kol")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(16)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: Tabulky

    @ViewBuilder
    private func standingsCards(_ s: CareerTournamentDetail.Standings) -> some View {
        let league = s.type == "league"
        ForEach(s.tables, id: \.label) { table in
            card(title: league ? "Ligová tabulka" : table.label, symbol: "tablecells", trailing: league ? "večery · legy · body" : "V · legy · body") {
                VStack(spacing: 0) {
                    ForEach(table.rows) { row in
                        Group {
                            if let p = row.player {
                                NavigationLink(value: CareerRoute.player(p.id)) { standingRow(row, league: league) }
                                    .buttonStyle(.plain)
                            } else {
                                standingRow(row, league: league)
                            }
                        }
                        .padding(.horizontal, 8)
                        .background(row.player?.isMe == true ? Theme.brand.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    if league || table.label == s.tables.last?.label {
                        Text(league ? (table.rows.count > 8
                                       ? "Body za večer: vítěz 5, finalista 3, semifinalisté 2. Po 15. večeru končí 9. a 10. místo, po 16. večeru jdou čtyři nejlepší na finálový večer."
                                       : "Body za večer: vítěz 5, finalista 3, semifinalisté 2. Čtyři nejlepší hrají play-off.")
                                    : "2 body za výhru, pak rozdíl legů. Dva nejlepší postupují do osmifinále.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.45))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 10)
                    }
                }
            }
        }
    }

    private func standingRow(_ row: CareerTournamentDetail.StandingRow, league: Bool) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: "\(row.position)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(row.advances ? Theme.brand : .white.opacity(0.45))
                .frame(width: 22, alignment: .trailing)
            CareerAvatar(name: row.player?.name ?? "", photo: row.player?.photo, isUser: row.player?.isMe ?? false, size: 26)
            Text(row.player.map { $0.isMe ? "\($0.name) (ty)" : $0.name } ?? "–")
                .font(.subheadline)
                .strikethrough(row.eliminated == true)
                .foregroundStyle(row.eliminated == true ? .white.opacity(0.45) : .white)
                .lineLimit(1)
            if row.eliminated == true {
                Text("vyřazen")
                    .font(.system(size: 10, weight: .bold))
                    .textCase(.uppercase)
                    .foregroundStyle(.red.opacity(0.85))
            }
            Spacer(minLength: 4)
            Text(verbatim: league ? "\(row.nightsWon ?? 0)" : "\(row.won)")
                .font(.caption).monospacedDigit().foregroundStyle(.white.opacity(0.5))
                .frame(width: 22, alignment: .trailing)
            Text(verbatim: "\(row.legsFor):\(row.legsAgainst)")
                .font(.caption).monospacedDigit().foregroundStyle(.white.opacity(0.5))
                .frame(width: 54, alignment: .trailing)
            Text(verbatim: "\(row.points)")
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .foregroundStyle(.white)
                .frame(width: 26, alignment: .trailing)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // MARK: Zápasy

    @ViewBuilder
    private func matches(_ d: CareerTournamentDetail) -> some View {
        let bracket = CareerBracket(d)
        // Skupiny a ligové večery zůstávají v seznamu, vyřazovací část je v pavoukovi
        let rounds = d.rounds.filter { !$0.matches.isEmpty && (bracket == nil || !($0.stage == nil || $0.stage == "knockout" || $0.stage == "playoff")) }
        if !rounds.isEmpty {
            let selected = rounds.first { $0.id == roundID } ?? defaultRound(rounds)
            card(title: "Zápasy", symbol: "list.bullet") {
                VStack(alignment: .leading, spacing: 10) {
                    Menu {
                        Picker("Kolo", selection: Binding(get: { selected.id }, set: { roundID = $0 })) {
                            ForEach(rounds) { r in Text(r.name).tag(r.id) }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(selected.name).font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.bold))
                        }
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.brand, in: Capsule())
                    }
                    Text(verbatim: "\(CareerText.date(selected.date)) · " + (selected.setsToWin > 1 ? "na \(selected.setsToWin) vítězné sety" : "na \(selected.legsToWin) vítězných legů"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.45))
                    VStack(spacing: 0) {
                        let list = selected.matches.filter { $0.status != "bye" }
                        ForEach(Array(list.enumerated()), id: \.element.id) { index, m in
                            CareerMatchRow(match: m)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 8)
                                .background(m.isUser ? Theme.brand.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            if index < list.count - 1 { Divider().overlay(.white.opacity(0.08)) }
                        }
                    }
                }
            }
        }
    }

    /// Kolo s tvým zápasem, jinak poslední rozehrané.
    private func defaultRound(_ rounds: [CareerTournamentDetail.Round]) -> CareerTournamentDetail.Round {
        rounds.last { r in r.matches.contains { $0.isUser } } ?? rounds.last { $0.status != "scheduled" } ?? rounds[0]
    }

    // MARK: Pomocné

    private func card<C: View>(title: String, symbol: String, trailing: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text(title.uppercased())
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.42))
                Spacer()
                if let trailing {
                    Text(trailing).font(.caption2).foregroundStyle(.white.opacity(0.35))
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func shortFormat(_ d: CareerTournamentDetail) -> String {
        switch d.structure {
        case "groups": "Skupiny"
        case "league": "Liga"
        default: "Pavouk"
        }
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

enum TournamentSheet: String, Identifiable {
    case info, prize
    var id: String { rawValue }
}

/// Informace o turnaji nebo prize money v listu z lišty.
struct CareerTournamentInfoSheet: View {
    let detail: CareerTournamentDetail
    let kind: TournamentSheet
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            switch kind {
            case .info:
                info(detail)
                if let q = detail.qualification { qualification(q, scheduled: detail.tournament.status == "scheduled") }
                source(detail)
            case .prize:
                prizeMoney(detail)
            }
        }
        .navigationTitle(kind == .info ? "O turnaji" : "Prize money")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } } }
    }

    @ViewBuilder
    private func info(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        let systems = t.rankingSystems ?? []
        Section {
            let tiles = infoTiles(d)
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(Array(stride(from: 0, to: tiles.count, by: 2)), id: \.self) { i in
                    GridRow {
                        tiles[i]
                        if i + 1 < tiles.count { tiles[i + 1] } else { Color.clear.gridCellUnsizedAxes([.horizontal, .vertical]) }
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } footer: {
            if t.dateSimulated ?? false { Text("Termín turnaje hra odhadla.") }
        }

        Section {
            if systems.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "minus.circle")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 36, height: 36)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Nezapočítává se").font(.subheadline.weight(.semibold))
                        Text("Hraje se jen o prize money.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else {
                ForEach(systems, id: \.self) { code in
                    let color = RankingGoal.color(code)
                    HStack(spacing: 12) {
                        Image(systemName: RankingGoal.symbol(code))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(color)
                            .frame(width: 36, height: 36)
                            .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(CareerText.system(code)).font(.subheadline.weight(.semibold))
                            if let goal = RankingGoal.target(code) {
                                Text(goal.label).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(color)
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text("Do žebříčků")
        } footer: {
            if !systems.isEmpty {
                Text(systems.count == 1 ? "Prize money z turnaje se připíše do tohoto žebříčku." : "Prize money z turnaje se připíše do všech \(systems.count) žebříčků.")
            }
        }
    }

    private func infoTiles(_ d: CareerTournamentDetail) -> [InfoTile] {
        let t = d.tournament
        var tiles: [InfoTile] = []
        if let n = t.entrants ?? t.fieldSize { tiles.append(InfoTile(symbol: "person.3.fill", title: "Pole", value: "\(n) hráčů")) }
        tiles.append(InfoTile(symbol: "point.3.connected.trianglepath.dotted", title: "Formát", value: formatLabel(d)))
        tiles.append(InfoTile(symbol: "ticket.fill", title: "Účast", value: requirement(t.entryRequirement)))
        if let entry = t.userEntry {
            tiles.append(InfoTile(symbol: entry == "registered" ? "checkmark.circle.fill" : "minus.circle.fill",
                                  title: "Tvoje účast",
                                  value: ["registered": "Přihlášen", "declined": "Vynecháno", "withdrawn": "Odstoupil"][entry] ?? entry,
                                  tint: entry == "registered" ? Theme.positive : nil))
        }
        return tiles
    }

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

    @ViewBuilder
    private func prizeMoney(_ d: CareerTournamentDetail) -> some View {
        let t = d.tournament
        let prizes = (t.prizeMoney?.values ?? [:]).sorted { order($0.key) < order($1.key) }
        let mine = d.userResult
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
        } footer: {
            if t.prizeSimulated {
                Text("Částky nejsou zveřejněné, hra je odhadla.")
            } else if prizes.contains(where: { $0.key == "night_winner_bonus" }) {
                Text("Bonus se vyplácí za každý vyhraný večer navíc k umístění.")
            }
        }
    }

    private func order(_ key: String) -> Int { CareerText.resultOrder.firstIndex(of: key) ?? 999 }

    @ViewBuilder
    private func source(_ d: CareerTournamentDetail) -> some View {
        if d.tournament.isSimulated || d.reference?.sourceName != nil {
            Section {
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if d.tournament.isSimulated { Text("Turnaj vygenerovala hra, nejde o skutečný turnaj.") }
                    if let ref = d.reference, let name = ref.sourceName { Text("Zdroj: \(name).") }
                }
            }
        }
    }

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
}

/// Dlaždice v listu „O turnaji“: ikona, popisek a hodnota.
private struct InfoTile: View {
    let symbol: String
    let title: String
    let value: String
    var tint: Color? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(tint ?? Theme.brand)
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(1)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
        .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension CareerTournamentDetail {
    /// Výsledek uživatele: vítěz finále, jinak kolo, ve kterém prohrál (u skupin/ligy podle tabulky).
    var userResult: String? {
        let knockout = rounds.filter { $0.stage == nil || $0.stage == "knockout" || $0.stage == "playoff" }
        for round in knockout.reversed() {
            guard let m = round.matches.first(where: { $0.isUser && $0.isPlayed }), let winner = m.winnerId else { continue }
            let meWon = (m.p1?.isMe == true && m.p1?.id == winner) || (m.p2?.isMe == true && m.p2?.id == winner)
            if meWon { return round.resultKey == "runner_up" ? "winner" : nil }
            return round.resultKey
        }
        if let standings, tournament.status == "completed" {
            for table in standings.tables {
                if let row = table.rows.first(where: { $0.player?.isMe == true }), !row.advances {
                    if standings.type == "groups" { return row.position == 3 ? "group_second" : (row.position == 4 ? "group_third" : nil) }
                    return ["fifth", "sixth", "seventh", "eighth", "ninth", "tenth"][safe: row.position - 5]
                }
            }
        }
        return nil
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
    nonisolated var nilIfEmpty: String? { isEmpty ? nil : self }
}

fileprivate extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// Obhajované proti získaným penězům jako dva pruhy (šedý = obhajoval, barevný = získal).
private struct DefenceBar: View {
    let defended: Double
    let earned: Double
    let tint: Color

    var body: some View {
        let top = max(defended, earned, 1)
        VStack(spacing: 4) {
            bar(defended / top, Color.white.opacity(0.22))
            bar(earned / top, tint)
        }
        .accessibilityHidden(true)
    }

    private func bar(_ fraction: Double, _ color: Color) -> some View {
        GeometryReader { g in
            Capsule().fill(Color.white.opacity(0.06))
                .overlay(alignment: .leading) {
                    Capsule().fill(color).frame(width: max(fraction > 0 ? 6 : 0, g.size.width * fraction))
                }
        }
        .frame(height: 6)
    }
}

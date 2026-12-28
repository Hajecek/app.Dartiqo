import SwiftUI

/// Všechny zápasy turnajů kola od prvního kola. Co zdroj u zápasu neuvádí, je nil.
struct FantasyRoundMatches: Decodable, Hashable {
    struct Player: Decodable, Hashable, Identifiable {
        var id: Int
        var name: String
        var country: String?
        var photo: FantasyPhoto?
    }
    struct Side: Decodable, Hashable {
        var playerId: Int
        var score: Int?
        var average: Double?
        var maximums180: Int?
        var checkouts100Plus: Int?
        var highestCheckout: Int?
        var checkoutPct: Double?
        var nineDarters: Int?

        var isEmpty: Bool { average == nil && maximums180 == nil && checkouts100Plus == nil && highestCheckout == nil && checkoutPct == nil }
    }
    struct Match: Decodable, Hashable, Identifiable {
        var id: Int
        var date: String?
        var format: String
        var resultType: String?
        var winner: String?
        var verified: Bool
        var source: String
        var a: Side
        var b: Side

        /// Vítěz nahoře, jak se výsledky běžně píšou.
        var sides: [Side] { winner == "B" ? [b, a] : [a, b] }
    }
    struct Round: Decodable, Hashable, Identifiable {
        var code: String
        var matches: [Match]
        var id: String { code }
    }
    struct Tournament: Decodable, Hashable, Identifiable {
        var id: Int
        var name: String
        var rounds: [Round]
    }

    var players: [Player]
    var tournaments: [Tournament]
}

/// Výsledky turnaje: kola od prvního po finále, hledání hráče napříč koly a detail každého zápasu.
struct FantasyMatchesScreen: View {
    let gameweek: FantasyGameweek

    @EnvironmentObject private var store: FantasyStore
    @State private var data: FantasyRoundMatches?
    @State private var players: [Int: FantasyRoundMatches.Player] = [:]
    @State private var failed = false
    @State private var tournamentID = 0
    @State private var round = ""
    @State private var query = ""
    @State private var detail: Opened?

    private struct Opened: Identifiable {
        var match: FantasyRoundMatches.Match
        var round: String
        var tournament: String
        var id: Int { match.id }
    }

    private var tournament: FantasyRoundMatches.Tournament? { data?.tournaments.first { $0.id == tournamentID } }

    /// Vybrané kolo, při hledání všechna kola, kde hráč hrál.
    private var shown: [FantasyRoundMatches.Round] {
        guard let t = tournament else { return [] }
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return t.rounds.filter { $0.code == round } }
        return t.rounds.compactMap { r in
            let hits = r.matches.filter { m in [m.a, m.b].contains { players[$0.playerId]?.name.localizedStandardContains(q) == true } }
            return hits.isEmpty ? nil : .init(code: r.code, matches: hits)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if let data {
                    if data.tournaments.isEmpty {
                        FantasyPlaceholder(symbol: "calendar", title: "Zatím žádné výsledky", text: "Zápasy se tu objeví, jakmile se dohrají.")
                    } else {
                        if data.tournaments.count > 1 {
                            FantasyChipPicker(options: data.tournaments.map(\.id), selection: $tournamentID, tint: store.clubColor, label: { id in data.tournaments.first { $0.id == id }?.name ?? "" })
                        }
                        if query.isEmpty, let t = tournament {
                            FantasyChipPicker(options: t.rounds.map(\.code), selection: $round, tint: store.clubColor, label: { Self.title($0) })
                        }
                        ForEach(shown) { section($0) }
                        if shown.isEmpty { FantasyPlaceholder(symbol: "magnifyingglass", title: "Nikdo takový tu nehrál", text: "Zkus jiné jméno nebo jiný turnaj.") }
                    }
                } else if failed {
                    VStack(spacing: 12) {
                        Text("Výsledky se nepodařilo načíst.").foregroundStyle(.secondary)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                } else {
                    FantasySkeleton(height: 44)
                    FantasySkeleton(height: 420)
                }
            }
            .padding(.vertical, 12)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(FantasyBackdrop(color: store.clubColor))
        .navigationTitle(tournament?.name ?? "Výsledky")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
        .autocorrectionDisabled()
        .task { if data == nil { await load() } }
        .onChange(of: tournamentID) { if tournament?.rounds.contains(where: { $0.code == round }) == false { round = tournament?.rounds.first?.code ?? "" } }
        .steadySheet(item: $detail) { o in
            FantasyMatchSheet(match: o.match, players: players, subtitle: "\(o.tournament), \(FantasyRound.name(o.round))")
                .presentationDetents([.medium, .large])
        }
    }

    private static func title(_ code: String) -> String {
        let n = FantasyRound.name(code)
        return n.prefix(1).uppercased() + n.dropFirst()
    }

    private func section(_ r: FantasyRoundMatches.Round) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(Self.title(r.code)).font(.title3.weight(.bold))
                Spacer()
                Text(Self.count(r.matches.count)).font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            LazyVStack(spacing: 0) {
                ForEach(r.matches) { m in
                    Button { detail = Opened(match: m, round: r.code, tournament: tournament?.name ?? "") } label: { row(m) }
                        .buttonStyle(FantasyPressStyle())
                    if m.id != r.matches.last?.id { Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 16) }
                }
            }
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private static func count(_ n: Int) -> String { n == 1 ? "1 zápas" : (2 ... 4).contains(n) ? "\(n) zápasy" : "\(n) zápasů" }

    private func row(_ m: FantasyRoundMatches.Match) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 6) {
                ForEach(Array(m.sides.enumerated()), id: \.offset) { i, s in
                    let won = i == 0 && m.winner != nil
                    HStack(spacing: 8) {
                        Text(players[s.playerId]?.name ?? "Neznámý hráč")
                            .font(.subheadline.weight(won ? .bold : .regular))
                            .foregroundStyle(won ? .primary : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        if let avg = s.average {
                            Text(avg, format: .number.precision(.fractionLength(2))).font(.footnote).foregroundStyle(.secondary).monospacedDigit()
                        }
                        Text(s.score.map(String.init) ?? "–")
                            .font(.system(size: 17, weight: .heavy).width(.expanded))
                            .foregroundStyle(won ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(.secondary))
                            .monospacedDigit()
                            .frame(minWidth: 24, alignment: .trailing)
                    }
                }
            }
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(m.sides.map { "\(players[$0.playerId]?.name ?? "Neznámý hráč") \($0.score.map(String.init) ?? "")" }.joined(separator: ", "))
        .accessibilityHint("Otevře detail zápasu")
        .accessibilityAddTraits(.isButton)
    }

    private func load() async {
        failed = false
        do {
            let d = try await store.matches(gameweek.id)
            players = Dictionary(d.players.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            tournamentID = d.tournaments.first?.id ?? 0
            round = d.tournaments.first?.rounds.first?.code ?? ""
            data = d
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}

/// Detail zápasu: skóre a statistiky obou hráčů proti sobě.
struct FantasyMatchSheet: View {
    let match: FantasyRoundMatches.Match
    let players: [Int: FantasyRoundMatches.Player]
    let subtitle: String

    @EnvironmentObject private var store: FantasyStore

    private var left: FantasyRoundMatches.Side { match.sides[0] }
    private var right: FantasyRoundMatches.Side { match.sides[1] }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 2) {
                    Text(subtitle).font(.subheadline.weight(.semibold))
                    if let date { Text(date).font(.footnote).foregroundStyle(.secondary) }
                }
                .multilineTextAlignment(.center)
                HStack(alignment: .top, spacing: 8) {
                    face(left, won: match.winner != nil)
                    VStack(spacing: 4) {
                        Text("\(left.score.map(String.init) ?? "–") : \(right.score.map(String.init) ?? "–")")
                            .font(FantasyStyle.display(34))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(match.format == "SETS" ? "na sety" : "na legy").font(.caption).foregroundStyle(.secondary)
                        if let note { Text(note).font(.caption.weight(.semibold)).foregroundStyle(.orange) }
                    }
                    .padding(.top, 14)
                    .fixedSize()
                    face(right, won: false)
                }
                if left.isEmpty && right.isEmpty {
                    Text("Podrobné statistiky k tomuto zápasu zdroj neuvádí.").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                } else {
                    VStack(spacing: 18) {
                        stat("Průměr na tři šipky", left.average, right.average, digits: 2)
                        stat("Počet 180", left.maximums180.map(Double.init), right.maximums180.map(Double.init))
                        stat("Zavření 100 a víc", left.checkouts100Plus.map(Double.init), right.checkouts100Plus.map(Double.init))
                        stat("Nejvyšší zavření", left.highestCheckout.map(Double.init), right.highestCheckout.map(Double.init), missing: (Self.noCheckout(left), Self.noCheckout(right)))
                        stat("Úspěšnost zavírání", left.checkoutPct, right.checkoutPct, digits: 1, unit: " %")
                        if (left.nineDarters ?? 0) + (right.nineDarters ?? 0) > 0 {
                            stat("Devítka", left.nineDarters.map(Double.init), right.nineDarters.map(Double.init))
                        }
                    }
                    .padding(18)
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                VStack(spacing: 4) {
                    Text("Zdroj: \(match.source)\(match.verified ? ", výsledek ověřený" : "")").font(.caption).foregroundStyle(.secondary)
                    FantasyPhotoCredit(photo: players[left.playerId]?.photo)
                    FantasyPhotoCredit(photo: players[right.playerId]?.photo)
                }
                .multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .padding(20)
            .padding(.top, 10)
        }
        .scrollIndicators(.hidden)
        .environment(\.colorScheme, .dark)
    }

    private var date: String? {
        match.date.flatMap { try? Date($0, strategy: .iso8601.year().month().day()) }?
            .formatted(Date.FormatStyle(locale: Locale(identifier: "cs_CZ"), timeZone: .gmt).day().month(.wide).year())
    }

    private var note: String? {
        switch match.resultType {
        case "RETIREMENT": "nedohráno"
        case "WALKOVER", "BYE": "bez hry"
        default: nil
        }
    }

    /// Kdo podle úplného záznamu nic nezavřel, nemá „–“ jako u chybějícího údaje.
    private static func noCheckout(_ s: FantasyRoundMatches.Side) -> String { s.highestCheckout == nil && s.checkouts100Plus == 0 ? "žádné" : "–" }

    private func face(_ s: FantasyRoundMatches.Side, won: Bool) -> some View {
        let p = players[s.playerId]
        return VStack(spacing: 8) {
            FantasyFace(name: p?.name, photo: p?.photo, color: won ? store.clubColor : Color(white: 0.55), size: 76)
            Text(p?.name ?? "Neznámý hráč").font(.subheadline.weight(.bold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            if let c = p?.country { Text(CareerText.flag(c)).font(.title3).accessibilityLabel(CareerText.countryName(c) ?? c) }
        }
        .frame(maxWidth: .infinity)
    }

    /// Hodnoty obou hráčů a pod nimi poměr; lepší hodnota je v barvě klubu.
    private func stat(_ title: String, _ l: Double?, _ r: Double?, digits: Int = 0, unit: String = "", missing: (String, String) = ("–", "–")) -> some View {
        let format: (Double?) -> String? = { v in v.map { $0.formatted(.number.precision(.fractionLength(digits))) + unit } }
        let lt = format(l) ?? missing.0, rt = format(r) ?? missing.1
        let total = (l ?? 0) + (r ?? 0)
        let share = total > 0 ? (l ?? 0) / total : 0.5
        let lead = l != nil && r != nil && l! > r!, trail = l != nil && r != nil && r! > l!
        return VStack(spacing: 7) {
            HStack {
                Text(lt).font(.body.weight(.heavy)).foregroundStyle(lead ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(.primary)).frame(maxWidth: .infinity, alignment: .leading)
                Text(title).font(.footnote).foregroundStyle(.secondary).fixedSize()
                Text(rt).font(.body.weight(.heavy)).foregroundStyle(trail ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(.primary)).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .monospacedDigit()
            GeometryReader { g in
                HStack(spacing: 4) {
                    Capsule().fill(lead ? store.clubColor : Color.white.opacity(0.25)).frame(width: max(4, (g.size.width - 4) * share))
                    Capsule().fill(trail ? store.clubColor : Color.white.opacity(0.25))
                }
            }
            .frame(height: 5)
            .opacity(l == nil || r == nil || total == 0 ? 0.3 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(players[left.playerId]?.name ?? "") \(lt), \(players[right.playerId]?.name ?? "") \(rt)")
    }
}

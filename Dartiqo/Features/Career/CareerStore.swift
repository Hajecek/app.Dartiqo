import SwiftUI
import Combine

/// Stav jedné otevřené kariéry, sdílený všemi záložkami. Server je zdroj pravdy:
/// každá akce vrací nový stav a `revision` dává záložkám vědět, že mají načíst svá data znovu.
@MainActor
final class CareerStore: ObservableObject {
    let careerID: String
    @Published private(set) var state: CareerState?
    @Published private(set) var busy = false
    @Published var error: String?
    @Published var playingMatch: Int?
    /// Živá simulace otevřená z přehledu.
    @Published var liveSim: LiveSim?
    /// Kalendář s posunem herního času.
    @Published var showTimeTravel = false
    /// Zvýší se po každém posunu času nebo rozhodnutí.
    @Published private(set) var revision = 0

    /// Zprávy z herního světa (nejnovější první). Načítají se po každém posunu času.
    @Published private(set) var news: [CareerNewsItem] = []
    /// Nejvyšší id zprávy, kterou už hráč viděl (pro odznak v toolbaru).
    @Published private(set) var lastSeenNewsID: Int?

    init(careerID: String) {
        self.careerID = careerID
        let stored = UserDefaults.standard.object(forKey: "career.newsSeen.\(careerID)") as? Int
        lastSeenNewsID = stored
    }

    var api: CareerAPI? { CareerAPI() }

    var unreadNews: Int {
        guard let seen = lastSeenNewsID else { return 0 }
        return news.filter { $0.id > seen }.count
    }

    func isUnread(_ item: CareerNewsItem) -> Bool {
        guard let seen = lastSeenNewsID else { return false }
        return item.id > seen
    }

    func loadNews() async {
        guard let api, let items = try? await api.news(careerID) else { return }
        news = items
        // První otevření kariéry: dosavadní zprávy nejsou „nové“.
        if lastSeenNewsID == nil { remember(items.map(\.id).max() ?? 0) }
    }

    // MARK: Články (AI)

    /// Hotové články podle id zprávy.
    @Published private(set) var articles: [Int: CareerNewsArticle] = [:]
    /// Server AI články nepíše (chybí klíč, výpadek) – aplikace použije vlastní šablony.
    @Published private(set) var articlesUnavailable = false
    private var articleTasks: [Int: Task<CareerNewsArticle?, Never>] = [:]

    func article(for newsID: Int) async -> CareerNewsArticle? {
        if let done = articles[newsID] { return done }
        if articlesUnavailable { return nil }
        if let running = articleTasks[newsID] { return await running.value }
        let task = Task<CareerNewsArticle?, Never> { [careerID] in
            guard let api = CareerAPI() else { return nil }
            do {
                return try await api.newsArticle(careerID, news: newsID)
            } catch let e as CareerAPIError where e.code == "ai_unavailable" {
                self.articlesUnavailable = true
                return nil
            } catch {
                return nil
            }
        }
        articleTasks[newsID] = task
        let result = await task.value
        articleTasks[newsID] = nil
        if let result {
            articles[newsID] = result
            if let i = news.firstIndex(where: { $0.id == newsID }) { news[i].article = result.summary }
        }
        return result
    }

    /// Dopíše články k nejnovějším zprávám, aby měl přehled zpráv hned skutečné titulky.
    func prefetchArticles(limit: Int = 4) async {
        for item in news.prefix(limit) where item.article == nil {
            guard !articlesUnavailable, !Task.isCancelled else { return }
            _ = await article(for: item.id)
        }
    }

    func markNewsRead() {
        guard let top = news.map(\.id).max(), top > (lastSeenNewsID ?? 0) else { return }
        remember(top)
    }

    private func remember(_ id: Int) {
        lastSeenNewsID = id
        UserDefaults.standard.set(id, forKey: "career.newsSeen.\(careerID)")
    }

    func reload() async {
        guard let api else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do {
            state = try await api.state(careerID)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    func advance(_ mode: String, until: String? = nil) async {
        guard let api, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            state = try await api.advance(careerID, mode: mode, until: until, version: state?.career.stateVersion)
            error = nil
            revision += 1
        } catch let e as CareerAPIError where e.status == 409 {
            error = e.message
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    struct LiveSim: Identifiable, Hashable {
        var matchID: Int
        var id: Int { matchID }
    }

    /// Zápas se rozehraje a místo hraní se otevře animovaná simulace, ve které občas zavíráš sám.
    func simulateLive(_ decision: CareerState.Decision) async {
        await decide(decision, "play", open: false)
        if let match = state?.activeMatchId, state?.career.gameStatus == "in_match" {
            liveSim = LiveSim(matchID: match)
        }
    }

    func liveSimClosed() {
        liveSim = nil
        revision += 1
        Task {
            await reload()
            if isIdle { await advance("next_event") }
        }
    }

    func decide(_ decision: CareerState.Decision, _ choice: String) async {
        await decide(decision, choice, open: true)
    }

    private func decide(_ decision: CareerState.Decision, _ choice: String, open: Bool) async {
        guard let api, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let response = try await api.decide(careerID, event: decision.eventId, choice: choice, version: state?.career.stateVersion)
            if let next = response.state { state = next } else { await reload() }
            error = nil
            revision += 1
            if open, choice == "play", let match = response.result?.match ?? response.state?.activeMatchId {
                playingMatch = match
            }
        } catch let e as CareerAPIError where e.status == 409 {
            error = e.message
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Akce mimo kalendář (trénink, vybavení, sponzor). Vrací chybu pro zobrazení u akce.
    func perform(_ action: (CareerAPI) async throws -> Void) async -> String? {
        guard let api else { return "Přihlas se ke svému účtu Dartiqo." }
        busy = true
        defer { busy = false }
        do {
            try await action(api)
            await reload()
            revision += 1
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    /// Po zavření zápasu: když je dohraný, posune čas k další události (další kolo turnaje se tak hned ukáže).
    func matchClosed() {
        playingMatch = nil
        revision += 1
        Task {
            await reload()
            if isIdle { await advance("next_event") }
        }
    }

    // MARK: Odvozené

    var isIdle: Bool { state?.career.gameStatus == "idle" && state?.pendingDecision == nil }
    var needsAttention: Bool { state?.pendingDecision != nil || state?.career.gameStatus == "in_match" }
}

extension CareerText {
    /// Pořadí výsledků od nejlepšího (pro prize money).
    static let resultOrder = [
        "winner", "runner_up", "semi_final", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "quarter_final",
        "last_16", "group_second", "group_third", "last_24", "last_32", "last_48", "last_64", "last_96", "last_128",
        "last_256", "last_512", "last_1024", "preliminary_last_16", "preliminary_last_32", "preliminary_last_64",
        "preliminary_last_128", "night_winner_bonus",
    ]

    static func result(_ key: String) -> String {
        switch key {
        case "winner": "Vítěz"
        case "runner_up": "Finále"
        case "semi_final": "Semifinále"
        case "quarter_final": "Čtvrtfinále"
        case "last_16": "Osmifinále"
        case "group_second": "3. místo ve skupině"
        case "group_third": "4. místo ve skupině"
        case "fifth": "5. místo"
        case "sixth": "6. místo"
        case "seventh": "7. místo"
        case "eighth": "8. místo"
        case "ninth": "9. místo"
        case "tenth": "10. místo"
        case "night_winner_bonus": "Bonus za vyhraný večer"
        default:
            if key.hasPrefix("preliminary_last_") { "Předkolo (\(key.dropFirst(17)))" }
            else if key.hasPrefix("last_") { "Posledních \(key.dropFirst(5))" }
            else { key }
        }
    }

    static func system(_ code: String) -> String {
        [
            "pdc_order_of_merit": "Světový žebříček",
            "protour_order_of_merit": "ProTour",
            "european_tour_order_of_merit": "European Tour",
            "players_championship_order_of_merit": "Players Championship",
            "challenge_tour_order_of_merit": "Challenge Tour",
            "development_tour_order_of_merit": "Development Tour",
            "qschool_order_of_merit": "Q-School",
            "regional_order_of_merit": "Regionální žebříček",
            "womens_series_order_of_merit": "Women's Series",
        ][code] ?? code
    }

    static func transaction(_ type: String) -> String {
        [
            "prize_money": "Prize money", "entry_fee": "Startovné", "travel": "Cestování", "membership": "Členství PDPA",
            "starting_balance": "Počáteční vklad", "sponsor": "Sponzoři", "training": "Trénink", "equipment": "Vybavení",
            "exhibition": "Exhibice", "bonus": "Bonusy",
        ][type] ?? type.replacingOccurrences(of: "_", with: " ").capitalized
    }

    /// „Obhajuješ £20 tis.“ – prize money z ročníku před dvěma lety.
    static func defending(_ d: CareerDefending, done: Bool = false) -> String {
        (done ? "Obhajoval jsi " : "Obhajuješ ") + compactMoney(d.amount)
    }

    /// „obhajuješ £20 tis. (světový), £5 tis. (ProTour)“ do jednořádkového popisu.
    static func defensesShort(_ list: [CareerDefense]) -> String? {
        guard !list.isEmpty else { return nil }
        return "obhajuješ " + list.map { compactMoney($0.value.amount) + " (" + ($0.ranking == .oom ? "světový" : "ProTour") + ")" }.joined(separator: ", ")
    }

    /// „za 3 dny“, „zítra“, „dnes“, „probíhá“.
    static func inDays(_ days: Int) -> String {
        switch days {
        case ..<0: "probíhá"
        case 0: "dnes"
        case 1: "zítra"
        case 2...4: "za \(days) dny"
        default: "za \(days) dní"
        }
    }

    /// „5 turnajů s obhajobou“.
    static func defenceCount(_ n: Int) -> String {
        switch n {
        case 1: "1 turnaj s obhajobou"
        case 2...4: "\(n) turnaje s obhajobou"
        default: "\(n) turnajů s obhajobou"
        }
    }

    /// Nejhorší výsledek, jehož prize money pokryje obhajovanou částku (`nil` = nepokryje ji ani výhra).
    static func breakEven(_ amount: Double, prizes: [String: Double?]) -> (result: String, prize: Double)? {
        let ranked = prizes.compactMap { key, value -> (String, Double)? in
            guard let value, value > 0, key != "night_winner_bonus", resultOrder.contains(key) else { return nil }
            return (key, value)
        }
        .sorted { resultOrder.firstIndex(of: $0.0)! > resultOrder.firstIndex(of: $1.0)! }
        return ranked.first { $0.1 >= amount }.map { (result: $0.0, prize: $0.1) }
    }

    /// „Finále 2026“ – za co peníze hráč získal.
    static func defendingSource(_ d: CareerDefending) -> String {
        [d.result.map { result($0) }, String(d.season)].compactMap { $0 }.joined(separator: " ")
    }

    static func compactMoney(_ value: Double) -> String {
        let a = abs(value)
        let sign = value < 0 ? "−" : ""
        if a >= 1_000_000 { return sign + "£" + String(format: "%.2f", a / 1_000_000).replacingOccurrences(of: ".", with: ",") + " mil." }
        if a >= 10_000 { return sign + "£" + String(Int((a / 1000).rounded())) + " tis." }
        return sign + money(a)
    }

    /// Vlajka podle kódu země (ISO 3166-1 alpha-3, u Spojeného království jeho části).
    static func flag(_ code: String?) -> String {
        guard let code = code?.uppercased() else { return "🏳️" }
        let subdivisions = ["ENG": "gbeng", "SCO": "gbsct", "WAL": "gbwls"]
        if let tag = subdivisions[code] {
            return "🏴" + tag.unicodeScalars.map { String(UnicodeScalar(0xE0000 + $0.value)!) }.joined() + String(UnicodeScalar(0xE007F)!)
        }
        let two = alpha2[code] ?? (code.count == 2 ? code : nil)
        guard let two else { return "🏳️" }
        return two.unicodeScalars.map { String(UnicodeScalar(127397 + $0.value)!) }.joined()
    }

    /// Česky název země podle stejného kódu jako u vlajky.
    static func countryName(_ code: String?) -> String? {
        guard let code = code?.uppercased() else { return nil }
        let own = ["ENG": "Anglie", "SCO": "Skotsko", "WAL": "Wales", "NIR": "Severní Irsko"]
        if let name = own[code] { return name }
        guard let two = alpha2[code] ?? (code.count == 2 ? code : nil) else { return nil }
        return Locale(identifier: "cs_CZ").localizedString(forRegionCode: two)
    }

    private static let alpha2: [String: String] = [
            "NIR": "GB", "IRL": "IE", "NED": "NL", "GER": "DE", "BEL": "BE", "AUT": "AT", "SUI": "CH", "POL": "PL", "CZE": "CZ",
            "SVK": "SK", "HUN": "HU", "SWE": "SE", "DEN": "DK", "NOR": "NO", "FIN": "FI", "LAT": "LV", "LTU": "LT", "EST": "EE",
            "FRA": "FR", "ESP": "ES", "POR": "PT", "ITA": "IT", "CRO": "HR", "SLO": "SI", "SRB": "RS", "ROU": "RO", "BUL": "BG",
            "GRE": "GR", "UKR": "UA", "RUS": "RU", "USA": "US", "CAN": "CA", "AUS": "AU", "NZL": "NZ", "JPN": "JP", "CHN": "CN",
            "HKG": "HK", "PHI": "PH", "SGP": "SG", "MAS": "MY", "THA": "TH", "IND": "IN", "RSA": "ZA", "BRA": "BR", "ARG": "AR",
            "GIB": "GI", "ISL": "IS", "LUX": "LU", "BAH": "BH", "KSA": "SA", "UAE": "AE", "GBR": "GB",
    ]

    static func gameDate(_ value: String) -> Date? {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(identifier: "UTC")
        parser.dateFormat = "yyyy-MM-dd"
        return parser.date(from: value)
    }

    /// „5.–7. června“ nebo „pá 5. června“.
    static func range(_ start: String, _ end: String) -> String {
        guard let s = gameDate(start), let e = gameDate(end) else { return start }
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.timeZone = TimeZone(identifier: "UTC")
        if start == end {
            f.dateFormat = "EEE d. MMMM"
            return f.string(from: s)
        }
        let cal = Calendar(identifier: .gregorian)
        f.dateFormat = "d. MMMM"
        let tail = f.string(from: e)
        if cal.component(.month, from: s) == cal.component(.month, from: e) {
            return "\(cal.component(.day, from: s)).–\(tail)"
        }
        return f.string(from: s) + " – " + tail
    }

    static func monthTitle(_ yearMonth: String) -> String {
        guard let d = gameDate(yearMonth + "-01") else { return yearMonth }
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: d).capitalized(with: Locale(identifier: "cs_CZ"))
    }

    static func tierSymbol(_ tier: String) -> String {
        switch tier {
        case "major": "trophy.fill"
        case "world_series": "globe.americas.fill"
        case "european": "globe.europe.africa.fill"
        case "protour": "target"
        case "challenge", "development": "chart.line.uptrend.xyaxis"
        case "qschool": "graduationcap.fill"
        case "womens": "person.2.fill"
        default: "flag.fill"
        }
    }

    static func tierColor(_ tier: String) -> Color {
        switch tier {
        case "major": .yellow
        case "world_series": .cyan
        case "european": .blue
        case "protour": .orange
        case "challenge": .teal
        case "development": .mint
        case "qschool": .purple
        default: .gray
        }
    }
}

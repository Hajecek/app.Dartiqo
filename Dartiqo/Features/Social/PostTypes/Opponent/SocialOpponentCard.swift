import SwiftUI

extension SocialOpponentSearch {
    /// Co může hráč s „Hledám soupeře“ udělat. Čistě ze stavu, ať to jde otestovat.
    nonisolated enum Action: Hashable {
        /// Autor: seznam zájemců (počet).
        case applicants(Int)
        /// Ostatní: nabídnout se (kolik už se jich nabízí).
        case offer(Int)
        /// Nabídl jsem se, můžu se stáhnout.
        case withdraw
        /// Domluveno online, autor zakládá hru.
        case play
        /// Hra už je založená (je kód lobby): autor se do ní vrací, nová se nezakládá.
        case resume
        /// Domluveno online, soupeř se připojí kódem.
        case joinLobby(String)
        /// Domluveno online, soupeř čeká, až autor hru založí.
        case waitForLobby
    }

    /// Jsem přijatý soupeř (server to řekne jen mně a autorovi).
    var iAmOpponent: Bool { myStatus == "accepted" }

    nonisolated func actions(isMine: Bool) -> [Action] {
        switch status {
        case .open:
            if isMine { return [.applicants(offers)] }
            return myStatus == "offered" ? [.withdraw] : [.offer(offers)]
        case .agreed:
            guard online else { return [] }
            if isMine { return [lobbyCode?.isEmpty == false ? .resume : .play] }
            guard myStatus == "accepted" else { return [] }
            if let code = lobbyCode, !code.isEmpty { return [.joinLobby(code)] }
            return [.waitForLobby]
        case .closed:
            return []
        }
    }
}

/// Texty „Hledám soupeře“ na jednom místě.
enum SocialOpponentCopy {
    static let title = "Hledám soupeře"
    static let icon = "person.2.fill"
    static let online = "Online"
    static let offline = "Offline"
    static let offered = "Nabídl ses"
    static let withdraw = "Stáhnout"
    static let withdrawMenu = "Stáhnout se"
    static let closeMenu = "Uzavřít nabídku"
    static let agreed = "Domluveno"
    static let closed = "Nabídka je uzavřená"
    static let play = "Hrát"
    static let resume = "Zpět do hry"
    static let joinLobby = "Připojit se"
    static let waitForLobby = "Až autor založí hru, objeví se tu Připojit se."
    static let accept = "Přijmout"
    static let noApplicants = "Zatím se nikdo nenabídl."

    static func applicants(_ count: Int) -> String { "Zájemci (\(count))" }

    static func take(_ offers: Int) -> String { offers > 0 ? "Beru · \(offers)" : "Beru" }

    /// „průměr 40–60“, „průměr od 40“, „průměr do 60“, bez rozsahu nil.
    static func level(min: Int?, max: Int?) -> String? {
        switch (min, max) {
        case let (min?, max?): "průměr \(min)–\(max)"
        case let (min?, nil): "průměr od \(min)"
        case let (nil, max?): "průměr do \(max)"
        case (nil, nil): nil
        }
    }

    nonisolated(unsafe) private static let whenFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "EEEE d. M. 'v' H:mm"
        return formatter
    }()

    /// „pátek 12. 12. v 19:00“.
    static func when(_ date: Date) -> String { whenFormat.string(from: date) }

    static func agreedWith(_ author: SocialAuthor, _ opponent: SocialAuthor) -> String {
        "\(agreed): @\(author.username) × @\(opponent.username)"
    }

    static func acceptMessage(_ applicant: SocialAuthor) -> String {
        "\(applicant.displayName) bude tvůj soupeř. Ostatním zájemcům se nabídka uzavře."
    }
}

/// „Hledám soupeře“ v kartě příspěvku: pravidla hry, termín, úroveň a podle stavu tlačítka.
/// Text příspěvku je nad kartou. Všechny akce vrací, jestli se povedly, ať haptika sedí se skutečným výsledkem.
struct SocialOpponentCard: View {
    let post: SocialPost
    let search: SocialOpponentSearch
    var onOffer: () async -> Bool = { true }
    var onWithdraw: () async -> Bool = { true }
    var onShowApplicants: () -> Void = {}
    var onPlay: () async -> Bool = { true }
    var onJoinLobby: (String) async -> Bool = { _ in true }
    var onProfile: (SocialAuthor) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sending = false
    @State private var success = 0
    @State private var failure = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Text(search.config.summary)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            details
            status
            let actions = search.actions(isMine: post.mine)
            if !actions.isEmpty {
                VStack(spacing: 8) {
                    ForEach(actions, id: \.self) { action in actionView(action) }
                }
            }
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: search)
        .sensoryFeedback(.success, trigger: success)
        .sensoryFeedback(.error, trigger: failure)
    }

    // MARK: Hlavička a podrobnosti

    private var header: some View {
        HStack(spacing: 8) {
            Label(SocialOpponentCopy.title, systemImage: SocialOpponentCopy.icon)
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.opponent)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Label(search.online ? SocialOpponentCopy.online : SocialOpponentCopy.offline, systemImage: search.online ? "wifi" : "mappin.and.ellipse")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.opponent)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.opponent.opacity(0.16), in: Capsule())
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 5) {
            detail("calendar", SocialOpponentCopy.when(search.date))
            if let level = SocialOpponentCopy.level(min: search.levelMin, max: search.levelMax) {
                detail("chart.bar.fill", level)
            }
            // Lokalita offline hry je místo příspěvku: ukazuje ji hlavička karty.
        }
    }

    private func detail(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.8))
        } icon: {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.5)).frame(width: 16)
        }
    }

    // MARK: Stav

    @ViewBuilder
    private var status: some View {
        switch search.status {
        case .open:
            if search.myStatus == "offered" {
                Text(SocialOpponentCopy.offered)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.positive)
            }
        case .agreed:
            if let opponent = search.opponent {
                HStack(spacing: 4) {
                    Text(SocialOpponentCopy.agreed + ":")
                    profileLink(post.author)
                    Text("×")
                    profileLink(opponent)
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.positive)
                .accessibilityElement(children: .contain)
            } else {
                Text(SocialOpponentCopy.agreed)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.positive)
            }
        case .closed:
            Text(SocialOpponentCopy.closed)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func profileLink(_ author: SocialAuthor) -> some View {
        Button { onProfile(author) } label: {
            Text("@" + author.username).underline()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Profil \(author.displayName)")
    }

    // MARK: Akce

    @ViewBuilder
    private func actionView(_ action: SocialOpponentSearch.Action) -> some View {
        switch action {
        case .applicants(let count):
            Button(action: onShowApplicants) { primaryLabel(SocialOpponentCopy.applicants(count)) }
                .buttonStyle(SocialTileStyle())
        case .offer(let offers):
            send { await onOffer() } label: { primaryLabel(SocialOpponentCopy.take(offers)) }
        case .withdraw:
            send { await onWithdraw() } label: { secondaryLabel(SocialOpponentCopy.withdraw) }
        case .play:
            send { await onPlay() } label: { primaryLabel(SocialOpponentCopy.play) }
        case .resume:
            send { await onPlay() } label: { primaryLabel(SocialOpponentCopy.resume) }
        case .joinLobby(let code):
            send { await onJoinLobby(code) } label: { primaryLabel(SocialOpponentCopy.joinLobby) }
        case .waitForLobby:
            Text(SocialOpponentCopy.waitForLobby)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func send<Label: View>(_ work: @escaping () async -> Bool, @ViewBuilder label: () -> Label) -> some View {
        Button {
            guard !sending else { return }
            sending = true
            Task {
                if await work() { success += 1 } else { failure += 1 }
                sending = false
            }
        } label: {
            label().opacity(sending ? 0.6 : 1)
        }
        .buttonStyle(SocialTileStyle())
    }

    private func primaryLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(Theme.opponent, in: Capsule())
    }

    private func secondaryLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(.white.opacity(0.1), in: Capsule())
    }
}

#Preview("Hledám soupeře") {
    let me = SocialAuthor(publicId: "u1", username: "michal", first: "Michal", last: "H.", photo: nil)
    let jana = SocialAuthor(publicId: "u2", username: "jana", first: "Jana", last: "Nováková", photo: nil)
    let petr = SocialAuthor(publicId: "u3", username: "petr", first: "Petr", last: "Svoboda", photo: nil)
    func make(
        _ status: SocialOpponentSearch.Status = .open, online: Bool = true, offers: Int = 2, myStatus: String? = nil,
        opponent: SocialAuthor? = nil, lobbyCode: String? = nil
    ) -> SocialOpponentSearch {
        SocialOpponentSearch(
            mode: .x01, startingScore: 501, outRule: .double, legsToWin: 2, setsToWin: 1, format: .firstTo, online: online,
            levelMin: 40, levelMax: 60, at: SocialDate.iso(.now.addingTimeInterval(2 * 86_400)), status: status, offers: offers,
            myStatus: myStatus, applicants: [], opponent: opponent, lobbyCode: lobbyCode
        )
    }
    func post(_ search: SocialOpponentSearch, mine: Bool) -> SocialPost {
        var post = SocialPost(id: "o", cursor: 1, kind: .findOpponent, body: "Dá někdo dvě legy?", createdAt: SocialDate.iso(.now), author: mine ? me : jana,
                              mine: mine, hidden: false, likes: 0, comments: 0, liked: false)
        post.opponent = search
        return post
    }
    let cases: [(SocialOpponentSearch, Bool)] = [
        (make(), false),
        (make(offers: 3), true),
        (make(offers: 3, myStatus: "offered"), false),
        (make(.agreed, opponent: petr), true),
        (make(.agreed, opponent: petr, lobbyCode: "K7QX"), true),
        (make(.agreed, opponent: petr, lobbyCode: "K7QX"), false),
        (make(.agreed, myStatus: "accepted", opponent: me), false),
        (make(.agreed, online: false, opponent: petr), true),
        (make(.agreed), false),
        (make(.closed), false)
    ]
    return ScrollView {
        VStack(spacing: 16) {
            ForEach(Array(cases.enumerated()), id: \.offset) { _, item in
                SocialOpponentCard(post: post(item.0, mine: item.1), search: item.0)
            }
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}

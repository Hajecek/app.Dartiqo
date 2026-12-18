#if DEBUG
import Foundation

/// Ukázková komunita (`DARTIQO_FANTASY_DEMO`): smyšlené kluby, ligy a přátelé, jen aby šly projít obrazovky.
/// Pořadí, viditelnost i obsah karet určuje ve skutečnosti výhradně server.
extension FantasyDemoBackend {
    private var me: FantasyLeaderboard.Club {
        .init(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 3, logo: clubLogo)
    }

    private func rival(_ i: Int) -> FantasyLeaderboard.Club {
        let names = ["Hospoda U Terče", "Treble Trouble", "Oche Lords", "Checkout Kings", "Arrows of Brno"]
        return .init(id: 200 + i, name: names[i % names.count], emblem: ["crown", "flame", "wolf", "star", "bullseye"][i % 5],
                     primaryColor: ["#FF5A5F", "#4DA3FF", "#33D17A", "#C17CFF", "#FF9F1C"][i % 5], secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 2 + i % 4)
    }

    private func seed() {
        guard demoLeagues.isEmpty && nextDemoID == 500 else { return }
        nextDemoID = 501
        let pts: [Double] = [412, 398, 377, 351, 340]
        var standings = (0..<4).map { i in
            FantasyLeagueDetail.Standing(rank: nil, movement: [1, -1, 0, 2][i], points: pts[i], lastGameweekPoints: [64, 51, 72, 40][i], club: rival(i), role: i == 0 ? "OWNER" : "MEMBER", isMe: false)
        }
        standings.insert(.init(rank: nil, movement: 1, points: 389, lastGameweekPoints: 77, club: me, role: "MEMBER", isMe: true), at: 2)
        for i in standings.indices { standings[i].rank = i + 1 }
        demoLeagues = [
            FantasyLeagueDetail(id: 41, name: "Hospoda U Terče", logo: "crown", visibility: "PRIVATE", type: "CLASSIC", members: standings.count, startGameweekSequence: 1,
                                description: "Čtvrteční parta od terče. Kdo prohraje kolo, platí první rundu.", maxMembers: 50, myRole: "MEMBER", isMember: true, invited: false,
                                inviteCode: nil, canManage: false, canRemove: false, standings: standings,
                                history: [
                                    .init(gameweekId: 6, sequence: 6, name: "Kolo 6", final: true, winner: .init(clubId: 1, name: clubName, points: 77), myPoints: 77, entries: 5),
                                    .init(gameweekId: 5, sequence: 5, name: "Kolo 5", final: true, winner: .init(clubId: 202, name: "Oche Lords", points: 81), myPoints: 58, entries: 5),
                                ]),
        ]
        let h2h = demoHeadToHead()
        demoLeagues.append(FantasyLeagueDetail(id: 42, name: "Souboje Ostrava", logo: "flame", visibility: "PRIVATE", type: "HEAD_TO_HEAD", members: 6, startGameweekSequence: 1,
                                               description: "Každé kolo jeden soupeř. Výhra 3 body, remíza 1.", maxMembers: 20, myRole: "MEMBER", isMember: true, invited: false,
                                               inviteCode: nil, canManage: false, canRemove: false, standings: standings, history: [], headToHead: h2h))
        demoInvites = [
            FantasyLeagueInvite(id: 9, expiresAt: nil, league: .init(id: 77, name: "Brněnská liga šipek", logo: "flame", visibility: "PRIVATE", type: "CLASSIC", members: 12, startGameweekSequence: 7),
                                inviter: .init(clubId: 203, name: "Checkout Kings")),
        ]
        demoNotifications = [
            .init(id: 3, type: "DEADLINE_24H", title: "Uzávěrka zítra", body: "Kolo 7 · Ukázka se uzavírá zítra. Zkontroluj sestavu.", read: false, createdAt: "2027-03-13 09:00:00"),
            .init(id: 2, type: "LEAGUE_INVITE", title: "Pozvánka do ligy Brněnská liga šipek", body: "Checkout Kings tě zve do fantasy ligy Brněnská liga šipek.", read: false, createdAt: "2027-03-12 18:20:00"),
            .init(id: 1, type: "GAMEWEEK_RESULT", title: "Kolo 6 je vyhodnocené", body: "77 bodů · 214. místo z 1 204. Odměna £0.4M.", read: true, createdAt: "2027-03-10 22:10:00"),
        ]
    }

    private func summary(_ d: FantasyLeagueDetail) -> FantasyLeagueSummary {
        let mine = d.standings.first { $0.isMe }
        return .init(id: d.id, name: d.name, logo: d.logo, visibility: d.visibility, type: d.type, members: d.members, startGameweekSequence: d.startGameweekSequence,
                     myRole: d.myRole, myRank: mine?.rank, myMovement: mine?.movement, myPoints: mine?.points)
    }

    func leagues() async throws -> FantasyLeagues {
        seed()
        try await Task.sleep(for: .milliseconds(200))
        return FantasyLeagues(leagues: demoLeagues.filter(\.isMember).map(summary), invites: demoInvites)
    }

    func publicLeagues(query: String) async throws -> [FantasyLeagueSummary] {
        let all = [
            FantasyLeagueSummary(id: 90, name: "Dartiqo Open League", logo: "star", visibility: "PUBLIC", type: "CLASSIC", members: 48, startGameweekSequence: 1),
            FantasyLeagueSummary(id: 91, name: "Šipkaři Morava", logo: "wolf", visibility: "PUBLIC", type: "CLASSIC", members: 23, startGameweekSequence: 3),
            FantasyLeagueSummary(id: 92, name: "Ton Eighty Club", logo: "flame", visibility: "PUBLIC", type: "CLASSIC", members: 9, startGameweekSequence: 7),
        ]
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    func league(_ id: Int) async throws -> FantasyLeagueDetail {
        seed()
        if let l = demoLeagues.first(where: { $0.id == id }) { return l }
        throw FantasyAPIError(message: "Liga neexistuje.", code: "NOT_FOUND", status: 404)
    }

    func createLeague(_ form: FantasyLeagueForm) async throws -> FantasyLeagueDetail {
        seed()
        nextDemoID += 1
        let code = String((0..<8).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! })
        let l = FantasyLeagueDetail(id: nextDemoID, name: form.body["name"] as? String ?? form.name, logo: form.logo, visibility: form.isPublic ? "PUBLIC" : "PRIVATE", type: form.headToHead ? "HEAD_TO_HEAD" : "CLASSIC",
                                    members: 1, startGameweekSequence: 7, description: form.description.isEmpty ? nil : form.description, maxMembers: 50, myRole: "OWNER",
                                    isMember: true, invited: false, inviteCode: code, canManage: true, canRemove: true,
                                    standings: [.init(rank: nil, movement: nil, points: 0, lastGameweekPoints: nil, club: me, role: "OWNER", isMe: true)], history: [])
        demoLeagues.append(l)
        return l
    }

    func joinLeague(code: String?, leagueID: Int?) async throws -> FantasyLeagueDetail {
        seed()
        if let code, code.filter(\.isLetter).count + code.filter(\.isNumber).count != 8 {
            throw FantasyAPIError(message: "Liga s tímto kódem neexistuje.", code: "INVALID_CODE", status: 422)
        }
        nextDemoID += 1
        let pub = try await publicLeagues(query: "").first { $0.id == leagueID }
        var standings = (0..<3).map { FantasyLeagueDetail.Standing(rank: $0 + 1, movement: 0, points: Double(300 - $0 * 25), lastGameweekPoints: 60, club: rival($0 + 1), role: $0 == 0 ? "OWNER" : "MEMBER", isMe: false) }
        standings.append(.init(rank: nil, movement: nil, points: 0, lastGameweekPoints: nil, club: me, role: "MEMBER", isMe: true))
        let l = FantasyLeagueDetail(id: pub?.id ?? nextDemoID, name: pub?.name ?? "Liga kamarádů", logo: pub?.logo ?? "bullseye", visibility: pub?.visibility ?? "PRIVATE", type: "CLASSIC",
                                    members: standings.count, startGameweekSequence: pub?.startGameweekSequence ?? 5, description: nil, maxMembers: 50, myRole: "MEMBER", isMember: true,
                                    invited: false, inviteCode: pub == nil ? nil : "OPEN7K2Q", canManage: false, canRemove: false, standings: standings, history: [])
        demoLeagues.append(l)
        return l
    }

    func inviteFriend(league: Int, publicId: String) async throws {
        try await Task.sleep(for: .milliseconds(250))
    }

    func respondInvite(_ id: Int, accept: Bool) async throws {
        guard let inv = demoInvites.first(where: { $0.id == id }) else { return }
        demoInvites.removeAll { $0.id == id }
        if accept {
            var l = try await joinLeague(code: nil, leagueID: nil)
            l.name = inv.league.name
            l.logo = inv.league.logo
            demoLeagues[demoLeagues.count - 1] = l
        }
    }

    func leaveLeague(_ id: Int) async throws {
        demoLeagues.removeAll { $0.id == id }
    }

    func removeMember(league: Int, club: Int) async throws {
        guard let i = demoLeagues.firstIndex(where: { $0.id == league }) else { return }
        demoLeagues[i].standings.removeAll { $0.club.id == club }
        demoLeagues[i].members = demoLeagues[i].standings.count
    }

    func friends() async throws -> FantasyFriends {
        let people: [(String, String, Int)] = [("Petr", "Novák", 0), ("Jana", "Dvořáková", 2), ("Tomáš", "Malý", 3)]
        var entries = people.map { p in
            FantasyFriends.Entry(user: FantasyUserRef(publicId: "demo-\(p.2)", username: p.0.lowercased(), first: p.0, last: p.1, photo: nil), isMe: false,
                                 club: .init(id: rival(p.2).id, name: rival(p.2).name, emblem: rival(p.2).emblem, primaryColor: rival(p.2).primaryColor, secondaryColor: "#0B0B0F", managerLevel: 3),
                                 points: [412, 377, 351][people.firstIndex { $0.2 == p.2 } ?? 0], globalRank: [88, 160, 301][people.firstIndex { $0.2 == p.2 } ?? 0], gameweeksPlayed: 6,
                                 lastGameweekPoints: [64, 72, 40][people.firstIndex { $0.2 == p.2 } ?? 0], rank: 0)
        }
        entries.append(.init(user: FantasyUserRef(publicId: "demo-me", username: "ja", first: "Já", last: nil, photo: nil), isMe: true,
                             club: .init(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", managerLevel: 3, logo: clubLogo),
                             points: 389, globalRank: 214, gameweeksPlayed: 6, lastGameweekPoints: 77, rank: 0))
        entries.sort { $0.points > $1.points }
        for i in entries.indices { entries[i].rank = i + 1 }
        return FantasyFriends(entries: entries, withoutClub: [.init(user: FantasyUserRef(publicId: "demo-9", username: "lucie", first: "Lucie", last: "Krátká", photo: nil))])
    }

    func setPrivacy(_ visibility: String) async throws {
        privacy = visibility
    }

    func notifications() async throws -> FantasyNotifications {
        seed()
        return FantasyNotifications(notifications: demoNotifications, unread: demoNotifications.filter { !$0.read }.count, hasMore: false)
    }

    func markNotificationsRead() async throws {
        for i in demoNotifications.indices { demoNotifications[i].read = true }
    }

    func notificationPreferences() async throws -> [FantasyNotificationPreference] {
        let types: [(String, String, String)] = [
            ("GAMEWEEK_OPEN", "Otevření kola", "Kolo"), ("DEADLINE_24H", "Uzávěrka za 24 hodin", "Kolo"), ("DEADLINE_2H", "Uzávěrka za 2 hodiny", "Kolo"),
            ("LINEUP_INVALID", "Neplatná sestava před uzávěrkou", "Sestava"), ("PLAYER_WITHDRAWN", "Hráč odstoupil z turnaje", "Sestava"),
            ("PLAYER_UNAVAILABLE", "Hráč v sestavě nebude hrát", "Sestava"), ("PLAYER_PERFORMANCE", "Výjimečný výkon hráče", "Výsledky"),
            ("RESULTS_UPDATED", "Opravené výsledky", "Výsledky"), ("GAMEWEEK_RESULT", "Výsledek kola", "Výsledky"), ("REWARD", "Odměna do rozpočtu", "Výsledky"),
            ("PRICE_CHANGE", "Změny cen tvých hráčů", "Trh"), ("LEAGUE_INVITE", "Pozvánka do ligy", "Komunita"), ("TROPHY", "Nová trofej", "Komunita"),
        ]
        return types.map { .init(type: $0.0, label: $0.1, group: $0.2, enabled: demoPreferences[$0.0] ?? true) }
    }

    func setNotificationPreference(_ type: String, enabled: Bool) async throws -> [FantasyNotificationPreference] {
        demoPreferences[type] = enabled
        return try await notificationPreferences()
    }

    func sharePreview(_ ref: FantasyShareRef) async throws -> FantasyShareCard {
        seed()
        let club = FantasyShareCard.Club(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", managerLevel: 3)
        let team = try await team()
        let players = team.players.map { FantasyShareCard.Player(name: $0.name, country: nil, category: $0.slot, role: $0.role, captain: $0.isCaptain && $0.position == nil, viceCaptain: $0.isViceCaptain, points: nil) }
        switch ref.kind {
        case .lineup:
            return FantasyShareCard(kind: "LINEUP", club: club, gameweek: nil, locked: false, players: players)
        case .result:
            return FantasyShareCard(kind: "GAMEWEEK_RESULT", club: club, gameweek: .init(id: 6, sequence: 6, name: "Kolo 6", status: "COMPLETED"), players: players,
                                    final: true, points: 77, rank: 214, participants: 1_204, reward: .init(amount: 400_000, display: "£0.4M"),
                                    bestPlayer: .init(name: players.first?.name ?? "", category: "SUPERSTAR", points: 34, captain: true))
        case .league:
            let l = demoLeagues.first { $0.id == ref.leagueID } ?? demoLeagues[0]
            return FantasyShareCard(kind: "LEAGUE", club: club, league: .init(id: l.id, name: l.name, logo: l.logo, visibility: l.visibility, members: l.members),
                                    myRank: l.standings.first { $0.isMe }?.rank,
                                    top: l.standings.prefix(3).map { .init(rank: $0.rank ?? 0, points: $0.points, club: .init(id: $0.club.id, name: $0.club.name, emblem: $0.club.emblem, primaryColor: $0.club.primaryColor)) },
                                    inviteCode: ref.includeCode ? l.inviteCode : nil)
        case .trophy:
            return FantasyShareCard(kind: "TROPHY", club: club, trophy: .init(id: 1, code: "GW_WINNER", title: "Vítěz kola", awardedAt: "2027-03-10 22:00:00"))
        }
    }
}
#endif

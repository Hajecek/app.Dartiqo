import Foundation
import Testing
@testable import Dartiqo

struct SocialOpponentCardTests {
    private static func search(
        status: SocialOpponentSearch.Status = .open, online: Bool = true, offers: Int = 0, myStatus: String? = nil, lobbyCode: String? = nil
    ) -> SocialOpponentSearch {
        SocialOpponentSearch(
            mode: .x01, startingScore: 501, outRule: .double, legsToWin: 2, setsToWin: 1, format: .firstTo, online: online,
            levelMin: 40, levelMax: 60, at: "2026-12-12T18:00:00Z", status: status, offers: offers, myStatus: myStatus,
            applicants: [], opponent: nil, lobbyCode: lobbyCode
        )
    }

    @Test func actionsOpen() {
        #expect(Self.search(offers: 3).actions(isMine: true) == [.applicants(3)])
        #expect(Self.search(offers: 0).actions(isMine: true) == [.applicants(0)])
        #expect(Self.search(offers: 2).actions(isMine: false) == [.offer(2)])
        // Odmítnutý nebo stažený hráč se může nabídnout znovu.
        #expect(Self.search(myStatus: "withdrawn").actions(isMine: false) == [.offer(0)])
        #expect(Self.search(myStatus: "declined").actions(isMine: false) == [.offer(0)])
    }

    @Test func actionsOffered() {
        #expect(Self.search(offers: 1, myStatus: "offered").actions(isMine: false) == [.withdraw])
    }

    @Test func actionsAgreedOnline() {
        #expect(Self.search(status: .agreed).actions(isMine: true) == [.play])
        // Hra už založená: autor se vrací, nezakládá novou.
        #expect(Self.search(status: .agreed, lobbyCode: "ABCD").actions(isMine: true) == [.resume])
        #expect(Self.search(status: .agreed, lobbyCode: "").actions(isMine: true) == [.play])
        #expect(Self.search(status: .agreed, myStatus: "accepted").actions(isMine: false) == [.waitForLobby])
        #expect(Self.search(status: .agreed, myStatus: "accepted", lobbyCode: "ABCD").actions(isMine: false) == [.joinLobby("ABCD")])
        // Ostatní vidí jen „Domluveno“.
        #expect(Self.search(status: .agreed, myStatus: "declined").actions(isMine: false).isEmpty)
        #expect(Self.search(status: .agreed).actions(isMine: false).isEmpty)
    }

    @Test func actionsAgreedOffline() {
        #expect(Self.search(status: .agreed, online: false).actions(isMine: true).isEmpty)
        #expect(Self.search(status: .agreed, online: false, myStatus: "accepted").actions(isMine: false).isEmpty)
    }

    @Test func actionsClosed() {
        #expect(Self.search(status: .closed).actions(isMine: true).isEmpty)
        #expect(Self.search(status: .closed, myStatus: "offered").actions(isMine: false).isEmpty)
    }

    @Test func copyLevelAndOffers() {
        #expect(SocialOpponentCopy.level(min: 40, max: 60) == "průměr 40–60")
        #expect(SocialOpponentCopy.level(min: 40, max: nil) == "průměr od 40")
        #expect(SocialOpponentCopy.level(min: nil, max: 60) == "průměr do 60")
        #expect(SocialOpponentCopy.level(min: nil, max: nil) == nil)
        #expect(SocialOpponentCopy.applicants(3) == "Zájemci (3)")
        #expect(SocialOpponentCopy.take(0) == "Beru")
        #expect(SocialOpponentCopy.take(2) == "Beru · 2")
    }
}

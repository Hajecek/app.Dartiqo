import XCTest
@testable import Dartiqo

final class MomentTriggerTests: XCTestCase {
    private func facts(
        credited: Int = 60, bust: Bool = false, checkout: Bool = false,
        wonLeg: Bool = false, wonMatch: Bool = false, isX01: Bool = true
    ) -> MomentVisitFacts {
        MomentVisitFacts(
            playerName: "Michal", credited: credited, bust: bust, checkout: checkout, remaining: 0,
            darts: ["T20", "T20", "T20"], leg: 2, set: nil, visitInLeg: 4,
            wonLeg: wonLeg, wonMatch: wonMatch, isX01: isX01
        )
    }

    func testOrdinaryVisitIsNotAMomentUnlessTheDiceSaySo() {
        XCTAssertNil(MomentTrigger.decide(facts(), roll: 0.9))
        XCTAssertEqual(MomentTrigger.decide(facts(), roll: 0.01)?.kind, .random)
    }

    func testOneEightyAndBigVisits() {
        XCTAssertEqual(MomentTrigger.decide(facts(credited: 180), roll: 1)?.kind, .oneEighty)
        XCTAssertEqual(MomentTrigger.decide(facts(credited: 140), roll: 1)?.kind, .bigVisit)
        XCTAssertNil(MomentTrigger.decide(facts(credited: 180, bust: true), roll: 1))
    }

    func testCheckoutsAndWins() {
        XCTAssertEqual(MomentTrigger.decide(facts(credited: 121, checkout: true, wonLeg: true), roll: 1)?.kind, .highCheckout)
        XCTAssertEqual(MomentTrigger.decide(facts(credited: 40, checkout: true, wonLeg: true), roll: 1)?.kind, .legWin)
        let win = MomentTrigger.decide(facts(credited: 40, checkout: true, wonLeg: true, wonMatch: true), roll: 1)
        XCTAssertEqual(win?.kind, .matchWin)
        XCTAssertEqual(win?.comment, "Michal vyhrává zápas zavřením 40!")
    }

    func testCricketOnlyCountsWins() {
        XCTAssertNil(MomentTrigger.decide(facts(credited: 180, isX01: false), roll: 1))
        XCTAssertEqual(MomentTrigger.decide(facts(wonLeg: true, isX01: false), roll: 1)?.kind, .legWin)
    }
}

import Foundation
import Testing
@testable import Dartiqo

struct CareerDefendingDecodeTests {
    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }

    @Test func calendarItemCarriesDefendedMoney() throws {
        let json = """
        [{"id":42,"name":"Players Championship 1","tier":"protour","start_date":"2028-02-07","end_date":"2028-02-07","city":null,"venue":null,
          "field_size":128,"is_ranking":true,"entry_requirement":"tour_card","is_simulated":false,"in_days":30,
          "defending":{"amount":20000,"result":"runner_up","season":2026,"tournament_id":7},
          "defending_protour":{"amount":15000,"result":"last_16","season":2027,"tournament_id":9},
          "qualification":null,"category":"Players Championship","entry":null,"registration":"upcoming","registration_event_id":5,
          "registration_date":"2028-01-31","date_simulated":true,"status":"scheduled"},
         {"id":43,"name":"Players Championship 2","tier":"protour","start_date":"2028-02-08","end_date":"2028-02-08","is_ranking":true,
          "is_simulated":false,"in_days":31,"defending":null,"status":"scheduled"}]
        """.data(using: .utf8)!
        let items = try decoder().decode([CareerCalendarItem].self, from: json)
        #expect(items[0].defending == CareerDefending(amount: 20000, result: "runner_up", season: 2026, tournamentId: 7))
        #expect(items[1].defending == nil)
        #expect(items[0].defenses.map(\.ranking) == [.oom, .protour])
        #expect(items[0].defenses.last?.value.season == 2027)
        #expect(items[1].defenses.isEmpty)
        #expect(CareerText.defensesShort(items[0].defenses) == "obhajuješ £20 tis. (světový), £15 tis. (ProTour)")
        #expect(CareerText.defending(items[0].defending!) == "Obhajuješ £20 tis.")
        #expect(CareerText.defendingSource(items[0].defending!) == "Finále 2026")
    }

    @Test func detailDefenceHasProjectionAndResult() throws {
        let json = """
        {"amount":10000,"result":"runner_up","season":2026,"tournament_id":7,"earned":15000,
         "projection":{"position_now":12,"amount_now":90000,"position_after":18,"amount_after":80000}}
        """.data(using: .utf8)!
        let d = try decoder().decode(CareerDefending.self, from: json)
        #expect(d.net == 5000)
        #expect(d.projection?.positionAfter == 18)
    }

    @Test func breakEvenPicksTheLowestResultCoveringTheDefence() {
        let prizes: [String: Double?] = ["winner": 15000, "runner_up": 10000, "semi_final": 5000, "quarter_final": 3000, "last_16": 2000, "last_128": nil, "night_winner_bonus": 50000]
        #expect(CareerText.breakEven(10000, prizes: prizes)?.result == "runner_up")
        #expect(CareerText.breakEven(2500, prizes: prizes)?.result == "quarter_final")
        #expect(CareerText.breakEven(1000, prizes: prizes)?.result == "last_16")
        #expect(CareerText.breakEven(20000, prizes: prizes) == nil)
        #expect(CareerText.defenceCount(1) == "1 turnaj s obhajobou")
        #expect(CareerText.defenceCount(4) == "4 turnaje s obhajobou")
        #expect(CareerText.defenceCount(7) == "7 turnajů s obhajobou")
        #expect(CareerText.inDays(1) == "zítra")
        #expect(CareerText.inDays(35) == "za 35 dní")
    }
}

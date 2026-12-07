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
}

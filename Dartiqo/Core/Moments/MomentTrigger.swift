import Foundation

/// Chvíle ze zápasu přes kameru, kterou si aplikace sama nahraje.
enum MomentKind: String, Codable, CaseIterable {
    case oneEighty
    case bigVisit
    case highCheckout
    case legWin
    case matchWin
    case random

    var title: String {
        switch self {
        case .oneEighty: return "180"
        case .bigVisit: return "Velké kolo"
        case .highCheckout: return "Vysoké zavření"
        case .legWin: return "Vyhraný leg"
        case .matchWin: return "Vyhraný zápas"
        case .random: return "Náhodný moment"
        }
    }

    var symbol: String {
        switch self {
        case .oneEighty: return "flame.fill"
        case .bigVisit: return "bolt.fill"
        case .highCheckout: return "checkmark.seal.fill"
        case .legWin: return "flag.checkered"
        case .matchWin: return "trophy.fill"
        case .random: return "dice.fill"
        }
    }

    /// Vyšší vyhrává, když jedno kolo splní víc věcí najednou.
    var rank: Int {
        switch self {
        case .matchWin: return 6
        case .oneEighty: return 5
        case .highCheckout: return 4
        case .legWin: return 3
        case .bigVisit: return 2
        case .random: return 1
        }
    }
}

/// Co se v kole stalo. Obrazovka zápasu to vyplní, `MomentTrigger` z toho pozná, jestli jde o Moment.
struct MomentVisitFacts: Equatable {
    var playerName: String
    var credited: Int
    var bust: Bool
    var checkout: Bool
    var remaining: Int
    var darts: [String]
    var leg: Int
    var set: Int?
    /// Kolikáté kolo tohoto hráče v legu (od 1).
    var visitInLeg: Int
    var wonLeg: Bool
    var wonMatch: Bool
    var isX01: Bool
}

struct MomentDecision: Equatable {
    var kind: MomentKind
    var comment: String
}

enum MomentTrigger {
    /// Šance, že se obyčejné kolo uloží jen tak pro radost.
    static let randomChance = 0.06
    /// Víc klipů z jednoho zápasu by zahltilo galerii.
    static let perMatchLimit = 15

    static func decide(_ facts: MomentVisitFacts, roll: Double = Double.random(in: 0..<1)) -> MomentDecision? {
        let name = facts.playerName
        let darts = facts.darts.joined(separator: " · ")
        if facts.wonMatch {
            let how = facts.isX01 && facts.checkout ? " zavřením \(facts.credited)" : ""
            return MomentDecision(kind: .matchWin, comment: "\(name) vyhrává zápas\(how)!")
        }
        if facts.isX01, !facts.bust, facts.credited == 180 {
            return MomentDecision(kind: .oneEighty, comment: "Maximum! \(name) hodil 180.")
        }
        if facts.isX01, facts.checkout, facts.credited >= 100 {
            return MomentDecision(kind: .highCheckout, comment: "\(name) zavřel \(facts.credited) (\(darts)).")
        }
        if facts.wonLeg {
            let how = facts.isX01 && facts.checkout ? " zavřením \(facts.credited)" : ""
            return MomentDecision(kind: .legWin, comment: "\(name) bere \(facts.leg). leg\(how).")
        }
        if facts.isX01, !facts.bust, facts.credited >= 140 {
            return MomentDecision(kind: .bigVisit, comment: "\(name) hodil \(facts.credited) (\(darts)).")
        }
        if roll < randomChance, !facts.darts.isEmpty {
            let score = facts.bust ? "přehoz" : "\(facts.credited)"
            return MomentDecision(kind: .random, comment: "\(name), \(facts.visitInLeg). kolo: \(score) (\(darts)).")
        }
        return nil
    }
}

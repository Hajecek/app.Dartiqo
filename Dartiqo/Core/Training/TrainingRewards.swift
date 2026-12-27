import Foundation

/// Jedna položka rozkladu XP za trénink.
struct TrainingXPLine: Identifiable, Equatable {
    var id: String
    var title: String
    var detail: String
    var symbol: String
    var amount: Int

    var signedText: String {
        amount > 0 ? "+\(amount)" : "\(amount)"
    }
}

/// Součet XP a řádků „za co“ za jednu tréninkovou session.
struct TrainingXPBreakdown: Equatable {
    var lines: [TrainingXPLine]
    var total: Int { lines.reduce(0) { $0 + $1.amount } }
    var hasAward: Bool { !lines.isEmpty }

    init(lines: [TrainingXPLine] = []) {
        self.lines = lines.filter { $0.amount != 0 }
    }
}

enum TrainingRewards {
    /// XP za dokončenou hru. Restart ani prázdný záznam nic nedají. Čtvrté a další dokončení stejné hry v jednom dni nechá jen 10 % základu.
    static func award(
        definition: TrainingDefinition,
        config: TrainingConfig,
        result: TrainingResult,
        completionsToday: Int,
        isRecord: Bool,
        isDaily: Bool,
        isWeekly: Bool
    ) -> TrainingXPBreakdown {
        guard result.darts > 0 else { return TrainingXPBreakdown() }
        let level = config.level == .adaptive ? .advanced : config.level
        let base: Int
        let levelLabel: String
        switch level {
        case .beginner:
            base = 20
            levelLabel = "Začátečník"
        case .pro:
            base = 70
            levelLabel = "Pro"
        case .advanced, .adaptive:
            base = 40
            levelLabel = "Pokročilý"
        }
        if completionsToday >= 3 {
            let farm = max(1, base / 10)
            return TrainingXPBreakdown(lines: [
                TrainingXPLine(
                    id: "farm",
                    title: "Opakování dnes",
                    detail: "Čtvrté a další dokončení \(definition.title) dává jen 10 % základu.",
                    symbol: "arrow.triangle.2.circlepath",
                    amount: farm
                )
            ])
        }
        var lines: [TrainingXPLine] = [
            TrainingXPLine(
                id: "base",
                title: "Základ",
                detail: "\(levelLabel) · \(definition.title)",
                symbol: "slider.horizontal.3",
                amount: base
            )
        ]
        if result.success {
            lines.append(TrainingXPLine(
                id: "success",
                title: "Splnění",
                detail: "Úkol dokončený úspěšně",
                symbol: "checkmark.circle.fill",
                amount: 30
            ))
        }
        let accuracy = result.accuracy ?? 0
        let accuracyXP = Int((min(1, max(0, accuracy)) * 20).rounded())
        if accuracyXP > 0 {
            lines.append(TrainingXPLine(
                id: "accuracy",
                title: "Přesnost",
                detail: "\(Int((accuracy * 100).rounded())) % úspěšných pokusů",
                symbol: "scope",
                amount: accuracyXP
            ))
        }
        if isRecord {
            lines.append(TrainingXPLine(
                id: "record",
                title: "Nový rekord",
                detail: "Lepší než předchozí nejlepší výsledek",
                symbol: "medal.fill",
                amount: 40
            ))
        }
        if accuracy >= 0.5 || result.bestStreak >= 3 {
            let detail: String
            if accuracy >= 0.5, result.bestStreak >= 3 {
                detail = "Přesnost aspoň 50 % a série \(result.bestStreak)"
            } else if accuracy >= 0.5 {
                detail = "Přesnost aspoň 50 %"
            } else {
                detail = "Série aspoň 3 zásahy"
            }
            lines.append(TrainingXPLine(
                id: "bonus",
                title: "Bonus",
                detail: detail,
                symbol: "flame.fill",
                amount: 15
            ))
        }
        if isDaily {
            lines.append(TrainingXPLine(
                id: "daily",
                title: "Denní výzva",
                detail: "Spuštěno z denní trojice",
                symbol: "flag.fill",
                amount: 50
            ))
        }
        if isWeekly {
            lines.append(TrainingXPLine(
                id: "weekly",
                title: "Týdenní výzva",
                detail: "Spuštěno z týdenního úkolu",
                symbol: "calendar",
                amount: 40
            ))
        }
        return TrainingXPBreakdown(lines: lines)
    }
}

enum TrainingAchievements {
    static let keys = [
        "first-training", "doubles-100", "checkouts-50", "first-180",
        "streak-7", "trainings-30", "tower", "bosses"
    ]

    static func title(_ key: String) -> String {
        switch key {
        case "first-training": return "První trénink"
        case "doubles-100": return "100 doublů"
        case "checkouts-50": return "50 checkoutů"
        case "first-180": return "První 180"
        case "streak-7": return "Sedm dní v řadě"
        case "trainings-30": return "30 tréninků"
        case "tower": return "Celá věž"
        case "bosses": return "Všichni bossové"
        default: return key
        }
    }

    static func symbol(_ key: String) -> String {
        switch key {
        case "first-training": return "figure.walk"
        case "doubles-100": return "circle.circle"
        case "checkouts-50": return "flag.checkered"
        case "first-180": return "flame.fill"
        case "streak-7": return "calendar"
        case "trainings-30": return "medal.fill"
        case "tower": return "building.2.fill"
        case "bosses": return "crown.fill"
        default: return "star.fill"
        }
    }

    static func earned(sessions: [TrainingSession], matchOneEighties: Int, streak: Int) -> Set<String> {
        let done = sessions.filter { $0.status == .completed }
        var keys = Set<String>()
        if !done.isEmpty { keys.insert("first-training") }
        let doubles = done.flatMap { $0.result?.tallies ?? [] }.filter { $0.key.hasPrefix("D") || $0.key == "Libovolný double" }.reduce(0) { $0 + $1.hits }
        if doubles >= 100 { keys.insert("doubles-100") }
        let checkouts = done.reduce(0) { $0 + ($1.result?.checkoutHits ?? 0) }
        if checkouts >= 50 { keys.insert("checkouts-50") }
        let trained180 = done.reduce(0) { $0 + ($1.result?.oneEighties ?? 0) }
        if matchOneEighties + trained180 > 0 { keys.insert("first-180") }
        if streak >= 7 { keys.insert("streak-7") }
        if done.count >= 30 { keys.insert("trainings-30") }
        if done.contains(where: { $0.definitionID == "tower" && $0.result?.success == true }) { keys.insert("tower") }
        if done.contains(where: { $0.definitionID == "boss" && $0.result?.success == true }) { keys.insert("bosses") }
        return keys
    }
}

enum TrainingStreaks {
    static func daily(sessions: [TrainingSession], now: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(sessions.compactMap { session -> Date? in
            guard session.status == .completed, let date = session.finishedAt else { return nil }
            return calendar.startOfDay(for: date)
        })
        guard !days.isEmpty else { return 0 }
        var cursor = calendar.startOfDay(for: now)
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor), days.contains(yesterday) else { return 0 }
            cursor = yesterday
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    static func weekly(sessions: [TrainingSession], now: Date = Date(), calendar: Calendar = .current) -> Int {
        let weeks = Set(sessions.compactMap { session -> DateComponents? in
            guard session.status == .completed, let date = session.finishedAt else { return nil }
            return calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        })
        var cursor = now
        var count = 0
        while true {
            let key = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: cursor)
            guard weeks.contains(key) else { break }
            count += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }
}

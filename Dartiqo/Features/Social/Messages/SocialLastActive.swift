import Foundation

/// Text „Aktivní …“ v hlavičce chatu a zelená tečka v seznamu konverzací.
/// Server posílá `lastActiveAt` z posledního použití přihlášení, které se zapisuje nejvýš jednou za 5 min.
enum SocialLastActive {
    /// „Aktivní teď“ = posledních 6 minut (zápis na serveru je po 5 min).
    static let nowWindow: TimeInterval = 6 * 60
    /// Starší aktivita se neukazuje.
    static let maxDays = 7

    private static let iso = ISO8601DateFormatter()

    static func date(_ iso: String?) -> Date? {
        guard let iso else { return nil }
        return self.iso.date(from: iso)
    }

    /// Aktivní teď (zelená tečka). S `activeNow` (nový server) rozhoduje server: aplikace je otevřená.
    /// Bez něj: posledních 6 minut.
    static func isNow(_ iso: String?, activeNow: Bool? = nil, now: Date) -> Bool {
        guard let date = date(iso) else { return false }
        if let activeNow { return activeNow }
        return now.timeIntervalSince(date) < nowWindow
    }

    /// „Aktivní teď“, „Aktivní před 12 min“, „Aktivní před 3 h“, „Aktivní včera“, „Aktivní před 4 dny“.
    /// Neznámé nebo starší než 7 dní: `nil` (hlavička pak ukáže @username).
    /// S `activeNow == false` je `iso` chvíle odchodu do pozadí a čas se počítá přesně od ní
    /// („Aktivní před chvílí“ první minutu).
    static func text(_ iso: String?, activeNow: Bool? = nil, now: Date, calendar: Calendar = .current) -> String? {
        guard let date = date(iso) else { return nil }
        // Čas ze serveru může být kvůli hodinám zařízení mírně „v budoucnu“.
        let seconds = max(0, now.timeIntervalSince(date))
        if let activeNow {
            if activeNow { return "Aktivní teď" }
            if seconds < 60 { return "Aktivní před chvílí" }
        } else if seconds < nowWindow {
            return "Aktivní teď"
        }
        if seconds < 3600 { return "Aktivní před \(Int(seconds / 60)) min" }
        if seconds < 86_400 { return "Aktivní před \(Int(seconds / 3600)) h" }
        guard seconds <= Double(maxDays) * 86_400 else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        if days <= 1 { return "Aktivní včera" }
        guard days <= maxDays else { return nil }
        return "Aktivní před \(days) \(daysWord(days))"
    }

    /// „před 1 dnem“, „před 2 dny“, „před 5 dny“ (7. pád).
    static func daysWord(_ days: Int) -> String {
        days == 1 ? "dnem" : "dny"
    }
}

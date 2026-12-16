import UIKit

/// Hlásí serveru, kdy je aplikace otevřená: při otevření a pak každou minutu, a hned při odchodu do pozadí.
/// Ostatní z toho vidí „Aktivní teď“ a po odchodu „Aktivní před…“ počítané přesně od té chvíle.
@MainActor
final class SocialActivityReporter {
    static let shared = SocialActivityReporter()

    /// Jak často hlásit „v popředí“ (server bere hráče za aktivního 150 s od posledního hlášení).
    static let interval: Duration = .seconds(60)

    private var heartbeat: Task<Void, Never>?

    /// Aplikace je v popředí: nahlásit hned a pak každou minutu.
    func foreground() {
        guard heartbeat == nil else { return }
        heartbeat = Task {
            while !Task.isCancelled {
                // Bez přihlášení (`nil`) se nic nehlásí.
                try? await SocialAPI()?.reportActivity(foreground: true)
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    /// Odchod do pozadí: přestat hlásit a dát vědět, že od teď je hráč pryč.
    /// Systém nechá požadavek doběhnout i po zavření aplikace (úloha na pozadí).
    func background() {
        guard heartbeat != nil else { return }
        stop()
        let task = BackgroundTask(name: "social-activity")
        Task {
            try? await SocialAPI()?.reportActivity(foreground: false)
            task.end()
        }
    }

    /// Odhlášení: nic nehlásit.
    func stop() {
        heartbeat?.cancel()
        heartbeat = nil
    }
}

/// Krátká úloha na pozadí, ukončená nejvýš jednou (vypršením i dokončením).
@MainActor
private final class BackgroundTask {
    private var id: UIBackgroundTaskIdentifier = .invalid

    init(name: String) {
        id = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            MainActor.assumeIsolated { self?.end() }
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}

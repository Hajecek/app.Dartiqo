import Foundation
import CoreLocation
import Observation

/// Poloha pro „Blízko mě“ a mapu. Jen „při používání“, nikam se neukládá; server dostane souřadnice
/// jen v dotazu (a Radar zaokrouhlené na ~10 m, když si hráč domovské místo uloží).
@MainActor @Observable final class TournamentLocation: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var coordinate: TournamentCoordinate?
    var status: CLAuthorizationStatus
    var failed = false

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var denied: Bool { status == .denied || status == .restricted }
    var allowed: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    /// Požádá o povolení (jen když ho hráč ještě neřešil) a zjistí polohu.
    func request() {
        failed = false
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if allowed {
            manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.status = status
            if self.allowed { self.manager.requestLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        let c = TournamentCoordinate(lat: last.coordinate.latitude, lng: last.coordinate.longitude)
        Task { @MainActor in self.coordinate = c }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.failed = true }
    }
}

/// Stav Tournament Hubu sdílený všemi záložkami: číselníky, poloha, uložené a moje účast.
/// Změna v detailu (uložit, jdu) se propíše do všech seznamů přes `apply`.
@MainActor @Observable final class TournamentHubModel {
    /// Jeden stav pro Hub, detail z pushe i kartu ve zprávě (cíle navigace nedědí prostředí z Hubu).
    static let shared = TournamentHubModel()

    /// Jiný účet nebo odhlášení: uložené a účast patřily předchozímu.
    func reset() {
        home = nil
        homeError = nil
        saved = []
        mine = nil
        listsError = nil
        overrides = [:]
    }

    enum Tab: String, CaseIterable, Identifiable {
        case discover, nearby, map, calendar, saved, mine
        var id: String { rawValue }
        var title: String {
            switch self {
            case .discover: "Objevit"
            case .nearby: "Blízko"
            case .map: "Mapa"
            case .calendar: "Kalendář"
            case .saved: "Uložené"
            case .mine: "Moje"
            }
        }
        var symbol: String {
            switch self {
            case .discover: "sparkles"
            case .nearby: "location.fill"
            case .map: "map.fill"
            case .calendar: "calendar"
            case .saved: "bookmark.fill"
            case .mine: "person.crop.circle.badge.checkmark"
            }
        }
    }

    var tab: Tab = .discover
    var meta: TournamentMeta?
    let location = TournamentLocation()
    /// Ruční filtr typu šipek na Objevit (nil = vše).
    var dartType: TournamentDartType?

    var home: TournamentHomeSections?
    var homeError: String?
    var homeLoading = false

    var saved: [Tournament] = []
    var mine: TournamentMine?
    var listsError: String?

    /// Změny z detailu, ať seznamy hned ukazují správný stav (id → turnaj).
    private(set) var overrides: [String: Tournament] = [:]

    var api: TournamentsAPI? { TournamentsAPI() }

    func current(_ t: Tournament) -> Tournament { overrides[t.id] ?? t }

    func apply(_ t: Tournament) {
        overrides[t.id] = t
        if t.saved == true {
            if !saved.contains(where: { $0.id == t.id }) { saved.insert(t, at: 0) }
        } else {
            saved.removeAll { $0.id == t.id }
        }
    }

    func loadMeta() async {
        guard meta == nil, let api else { return }
        meta = try? await api.meta()
    }

    func loadHome() async {
        guard let api else { homeError = "Přihlas se k Dartiqo účtu, ať vidíš turnaje."; return }
        homeLoading = true
        defer { homeLoading = false }
        do {
            home = try await api.home(near: location.coordinate, type: dartType)
            homeError = nil
        } catch {
            homeError = error.localizedDescription
        }
    }

    func loadSaved() async {
        guard let api else { return }
        do {
            saved = try await api.saved().items
            listsError = nil
        } catch {
            listsError = error.localizedDescription
        }
    }

    func loadMine() async {
        guard let api else { return }
        do {
            mine = try await api.mine()
            listsError = nil
        } catch {
            listsError = error.localizedDescription
        }
    }

    func toggleSaved(_ t: Tournament) async throws {
        guard let api else { return }
        let on = !(current(t).saved ?? false)
        try await api.setSaved(t.id, on)
        var copy = current(t)
        copy.saved = on
        apply(copy)
    }

    func regions(for country: String?) -> [String] {
        guard let country else { return [] }
        return meta?.countries.first { $0.code == country }?.regions ?? []
    }
}

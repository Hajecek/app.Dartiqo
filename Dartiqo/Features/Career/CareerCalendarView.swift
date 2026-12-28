import SwiftUI

/// Kalendář sezóny po měsících. Filtr: nadcházející, moje přihlášky, odehrané, vše.
struct CareerCalendarView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var items: [CareerCalendarItem] = []
    @State private var filter: Filter = .upcoming
    @State private var search = ""
    @State private var error: String?
    @State private var loaded = false

    enum Filter: String, CaseIterable, Identifiable {
        case upcoming = "Nadcházející", mine = "Moje", played = "Odehrané", all = "Vše"
        var id: String { rawValue }
    }

    var body: some View {
        List {
            Section {
                Picker("Filtr", selection: $filter) {
                    ForEach(Filter.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if let error {
                Section { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red) }
            }
            ForEach(months, id: \.self) { month in
                Section(CareerText.monthTitle(month)) {
                    ForEach(grouped[month] ?? []) { t in
                        NavigationLink(value: CareerRoute.tournament(t.id)) {
                            CareerTournamentRow(name: t.name, tier: t.tier, start: t.startDate, end: t.endDate, badge: badge(t), detail: detail(t), locked: locked(t),
                                                defenses: t.status == "cancelled" ? [] : t.defenses)
                        }
                    }
                }
            }
            if loaded && months.isEmpty {
                ContentUnavailableView(emptyTitle, systemImage: "calendar.badge.exclamationmark", description: Text(emptyText))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .readableList()
        .navigationTitle("Kalendář")
        .smallTitleOnPad()
        .searchable(text: $search, prompt: "Hledat turnaj")
        .overlay { if !loaded { ProgressView() } }
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    private var filtered: [CareerCalendarItem] {
        let today = store.state?.career.currentGameDate ?? ""
        let base: [CareerCalendarItem] = switch filter {
        case .upcoming: items.filter { $0.endDate >= today && $0.status != "completed" && $0.status != "cancelled" }
        case .mine: items.filter(\.isMine)
        case .played: items.filter { $0.status == "completed" }.reversed()
        case .all: items
        }
        let q = search.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? base : base.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    private var grouped: [String: [CareerCalendarItem]] { Dictionary(grouping: filtered, by: \.month) }

    private var months: [String] {
        let keys = Array(grouped.keys)
        return filter == .played ? keys.sorted(by: >) : keys.sorted()
    }

    private func badge(_ t: CareerCalendarItem) -> String? {
        if t.registration == "open" { return "Přihláška" }
        if t.qualification == "qualified" { return "Postupuješ" }
        if t.isMine { return t.status == "completed" ? "Hrál jsi" : "Přihlášen" }
        return nil
    }

    /// Nadcházející turnaj, na který hráč nesmí (majory a World Series řeší kvalifikace, ty se nešedí).
    private func locked(_ t: CareerCalendarItem) -> Bool {
        t.registration == "not_eligible" && t.tier != "major" && t.tier != "world_series" && !t.isMine && t.status != "completed" && t.status != "cancelled"
    }

    private func detail(_ t: CareerCalendarItem) -> String {
        var parts = [CareerText.tier(t.tier), CareerText.range(t.startDate, t.endDate) + ((t.dateSimulated ?? false) ? "*" : "")]
        switch t.status {
        case "in_progress": parts.append("probíhá")
        case "cancelled": parts.append("zrušeno")
        default: break
        }
        if !t.isRanking { parts.append("neranking") }
        return parts.joined(separator: " · ")
    }

    private var emptyTitle: String { filter == .mine ? "Žádné přihlášky" : "Nic tu není" }
    private var emptyText: String {
        filter == .mine ? "Na turnaje se přihlásíš, když přijde termín registrace. Uvidíš ho v Přehledu." : "Zkus jiný filtr nebo hledání."
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            items = try await api.calendar(store.careerID)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        loaded = true
    }
}

import SwiftUI

/// Otevřená kariéra přes celou obrazovku s vlastními záložkami. Herní čas a rozhodnutí
/// jsou v liště nad tab barem, takže jdou ovládat z kterékoli záložky.
struct CareerShellView: View {
    @StateObject private var store: CareerStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: Tab = .overview
    @State private var showNews = false

    enum Tab: Hashable { case overview, calendar, rankings, money, player }

    init(careerID: String) {
        _store = StateObject(wrappedValue: CareerStore(careerID: careerID))
    }

    var body: some View {
        TabView(selection: $tab) {
            SwiftUI.Tab("Přehled", systemImage: "house.fill", value: Tab.overview) {
                stack { CareerOverviewView(openTab: { tab = $0 }) }
            }
            SwiftUI.Tab("Kalendář", systemImage: "calendar", value: Tab.calendar) {
                stack { CareerCalendarView() }
            }
            SwiftUI.Tab("Žebříčky", systemImage: "list.number", value: Tab.rankings) {
                stack { CareerRankingsView() }
            }
            SwiftUI.Tab("Peníze", systemImage: "sterlingsign.circle.fill", value: Tab.money) {
                stack { CareerMoneyView() }
            }
            SwiftUI.Tab("Hráč", systemImage: "person.crop.circle.fill", value: Tab.player) {
                stack { CareerProfileView() }
            }
        }
        .tint(Theme.accent)
        .tabViewBottomAccessory {
            CareerTimeBar(showDecision: { tab = .overview })
        }
        .sheet(isPresented: $showNews) {
            CareerNewsSheet()
                .environmentObject(store)
                .environmentObject(appStore)
        }
        .environmentObject(store)
        .task { await store.reload() }
        .task(id: store.revision) { await store.loadNews() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.reload() } }
        }
        .sheet(isPresented: $store.showTimeTravel) {
            CareerTimeTravelView(onDecision: { tab = .overview })
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationBackground(.black)
        }
        .fullScreenCover(item: Binding(
            get: { store.playingMatch.map(PlayingMatch.init) },
            set: { if $0 == nil, store.playingMatch != nil { store.matchClosed() } }
        )) { item in
            CareerMatchView(careerID: store.careerID, matchID: item.id) {
                store.matchClosed()
            }
            .environmentObject(appStore)
        }
        .fullScreenCover(item: Binding(
            get: { store.liveSim },
            set: { if $0 == nil, store.liveSim != nil { store.liveSimClosed() } }
        )) { sim in
            CareerLiveSimView(careerID: store.careerID, matchID: sim.matchID) {
                store.liveSimClosed()
            }
        }
    }

    private func stack<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationStack {
            content()
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("Zavřít kariéru")
                    }
                    ToolbarSpacer(.fixed, placement: .topBarLeading)
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showNews = true
                        } label: {
                            CareerToolbarIcon(symbol: "newspaper",
                                              badge: store.unreadNews > 0 ? "\(min(store.unreadNews, 99))" : nil,
                                              tint: .white)
                        }
                        .accessibilityLabel(store.unreadNews > 0 ? "Zprávy, \(store.unreadNews) nových" : "Zprávy")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            store.showTimeTravel = true
                        } label: {
                            Image(systemName: "forward.fill")
                        }
                        .accessibilityLabel("Posunout herní čas")
                    }
                }
                .navigationDestination(for: CareerRoute.self) { route in
                    switch route {
                    case .tournament(let id): CareerTournamentView(tournamentID: id)
                    case .player(let id): CareerPlayerView(playerID: id)
                    }
                }
        }
    }
}

enum CareerRoute: Hashable {
    case tournament(Int)
    case player(Int)
}

private struct PlayingMatch: Identifiable {
    let id: Int
}

/// Lišta herního času: datum, co čeká, a posun času.
struct CareerTimeBar: View {
    var showDecision: () -> Void = {}
    @EnvironmentObject private var store: CareerStore
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        Button(action: primary) {
            bar
        }
        .buttonStyle(.plain)
        .disabled(store.busy || store.state == nil)
    }

    /// Klepnutí na lištu: otevře rozehraný zápas, ukáže čekající rozhodnutí, jinak posune čas.
    private func primary() {
        guard let s = store.state else { return }
        if s.career.gameStatus == "in_match", let match = s.activeMatchId {
            store.playingMatch = match
        } else if let d = s.pendingDecision {
            playOrShow(d)
        } else {
            store.showTimeTravel = true
        }
    }

    /// Tvůj zápas v turnaji jde otevřít rovnou; ostatní rozhodnutí (přihláška, konec sezóny) ukáže Přehled.
    private func canPlay(_ d: CareerState.Decision) -> Bool {
        d.type == "round" && d.options.contains { $0.choice == "play" && $0.available }
    }

    private func playOrShow(_ d: CareerState.Decision) {
        if canPlay(d) {
            Task { await store.decide(d, "play") }
        } else {
            showDecision()
        }
    }

    private var bar: some View {
        HStack(spacing: 10) {
            if placement != .inline {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(store.needsAttention ? Theme.brand : .secondary)
                    .symbolEffect(.pulse, isActive: store.needsAttention)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(dateText)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if placement != .inline {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            action
        }
        .padding(.horizontal, placement == .inline ? 4 : 6)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var action: some View {
        if store.busy {
            ProgressView()
        } else if store.state?.career.gameStatus == "in_match", let match = store.state?.activeMatchId {
            Button("Hrát") { store.playingMatch = match }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accentFill)
                .foregroundStyle(Theme.onAccent)
        } else if let d = store.state?.pendingDecision {
            Button(canPlay(d) ? "Hrát" : "Rozhodnout") { playOrShow(d) }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accentFill)
                .foregroundStyle(Theme.onAccent)
        } else {
            Menu {
                Button("Otevřít kalendář", systemImage: "calendar") { store.showTimeTravel = true }
                Button("O jeden den", systemImage: "sun.max") { Task { await store.advance("day") } }
                Button("K dalšímu turnaji", systemImage: "trophy") { Task { await store.advance("next_tournament") } }
            } label: {
                Label("Dál", systemImage: "forward.fill")
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .padding(.horizontal, 6)
            } primaryAction: {
                store.showTimeTravel = true
            }
            .accessibilityLabel("Posunout čas na další událost")
            .accessibilityHint("Podržením vybereš jiný posun")
        }
    }

    private var icon: String {
        if store.state?.career.gameStatus == "in_match" { return "target" }
        if store.state?.pendingDecision != nil { return "exclamationmark.circle.fill" }
        return "calendar"
    }

    private var dateText: String {
        guard let s = store.state else { return "Načítám…" }
        return CareerText.date(s.career.currentGameDate)
    }

    private var status: String {
        guard let s = store.state else { return " " }
        if s.career.gameStatus == "in_match" { return "Rozehraný zápas" }
        if let d = s.pendingDecision { return d.tournament?.name ?? d.title }
        if let next = s.upcomingEvents.first { return "Další: " + next.title }
        return "Sezóna \(s.career.currentSeason)"
    }
}

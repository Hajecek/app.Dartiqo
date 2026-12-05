import SwiftUI

/// Kariérní zápas v klasické obrazovce X01 (`MatchView`). Šipky i soupeře (AI) počítá kariérní server,
/// telefon si z nich přehrává stejný zápas jako u online hry. Dosimulování je samostatná volba v horní liště.
struct CareerMatchView: View {
    let careerID: String
    let matchID: Int
    var onClose: () -> Void

    @EnvironmentObject private var store: AppStore
    @State private var link: OnlineMatchLink?
    @State private var finished: CareerMatch?
    @State private var error: String?
    @State private var simulating = false
    @State private var showForecast = false
    /// Dosimulovaný právě teď: výsledek se odkrývá leg po legu.
    @State private var animateResult = false
    /// Zápas rozehraný jako živá simulace se otevírá zase v ní.
    @State private var live: String?

    var body: some View {
        Group {
            if live != nil {
                CareerLiveSimView(careerID: careerID, matchID: matchID, onClose: onClose)
            } else if let finished {
                CareerMatchResult(match: finished, animate: animateResult, onClose: onClose)
                    .transition(.opacity)
            } else if let link {
                NavigationStack {
                    MatchView(online: link, onOnlineExit: onClose, onOnlineCancel: onClose, onSimulate: {
                        showForecast = true
                    })
                }
                .sheet(isPresented: $showForecast) {
                    CareerSimulateSheet(careerID: careerID, matchID: matchID) {
                        Task { await simulate() }
                    }
                }
                .overlay {
                    if simulating {
                        ZStack {
                            Color.black.opacity(0.55).ignoresSafeArea()
                            ProgressView("Hraju zbytek zápasu…")
                                .padding(24)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                }
            } else if let error {
                NavigationStack {
                    ContentUnavailableView("Zápas se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít", action: onClose) } }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity).background(MatchColors.background)
            }
        }
        .preferredColorScheme(.dark)
        .task { await load() }
    }

    private func load() async {
        guard let api = CareerAPI() else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do {
            let match = try await api.match(careerID, match: matchID)
            if match.finished {
                finished = match
            } else if let mode = match.live {
                live = mode
            } else {
                link = OnlineMatchLink(career: careerID, match: match, profileID: store.profile?.id)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Zbytek zápasu dohraje server simulací od aktuálního skóre.
    private func simulate() async {
        guard let api = CareerAPI(), !simulating else { return }
        simulating = true
        defer { simulating = false }
        do {
            let state = try await api.state(careerID)
            if let decision = state.pendingDecision, decision.type == "round" {
                _ = try await api.decide(careerID, event: decision.eventId, choice: "simulate", version: state.career.stateVersion)
            }
            let match = try await api.match(careerID, match: matchID)
            if match.finished {
                animateResult = true
                withAnimation(.easeInOut(duration: 0.3)) { finished = match }
            }
        } catch {
            link?.notice = error.localizedDescription
        }
    }
}

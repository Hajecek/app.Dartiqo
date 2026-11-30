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

    var body: some View {
        Group {
            if let finished {
                CareerMatchResult(match: finished, onClose: onClose)
            } else if let link {
                NavigationStack {
                    MatchView(online: link, onOnlineExit: onClose, onOnlineCancel: onClose, onSimulate: {
                        Task { await simulate() }
                    })
                }
                .overlay {
                    if simulating {
                        ZStack {
                            Color.black.opacity(0.55).ignoresSafeArea()
                            ProgressView("Simuluji zbytek zápasu…")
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
            if match.finished { finished = match }
        } catch {
            link?.notice = error.localizedDescription
        }
    }
}

/// Výsledek dosimulovaného zápasu (šipky po simulaci nejsou, jen skóre a statistiky).
private struct CareerMatchResult: View {
    let match: CareerMatch
    var onClose: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                let userID = match.userPlayerId ?? match.userSlot.flatMap { match.players.indices.contains($0) ? match.players[$0].id : nil }
                let won = match.winnerId != nil && match.winnerId == userID
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 56))
                    .foregroundStyle(won ? Theme.brand : .white.opacity(0.6))
                Text(won ? "Výhra" : "Prohra").font(AppFont.display(40))
                if let r = match.result {
                    let me = r.p1.id == userID ? r.p1 : r.p2
                    let them = r.p1.id == userID ? r.p2 : r.p1
                    Text(match.setsToWin > 1 ? "\(me.sets) : \(them.sets)" : "\(me.legs) : \(them.legs)")
                        .font(AppFont.display(56))
                        .monospacedDigit()
                    if match.setsToWin > 1 { Text("v setech").foregroundStyle(.secondary) }
                    VStack(spacing: 0) {
                        line(me, label: "Ty")
                        Divider().overlay(Color.white.opacity(0.1))
                        line(them, label: them.name)
                    }
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                Text("Zbytek zápasu se dosimuloval. Výsledek je zapsaný v kariéře.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                Spacer()
                Button(action: onClose) {
                    Label("Zpět do kariéry", systemImage: "trophy.fill")
                        .font(.headline)
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(MatchColors.finish).interactive(), in: Capsule())
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MatchColors.background.ignoresSafeArea())
            .foregroundStyle(.white)
            .navigationTitle(match.round ?? "Zápas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít", action: onClose) } }
        }
    }

    private func line(_ s: CareerMatch.Side, label: String) -> some View {
        HStack {
            Text(label).font(.headline).lineLimit(1)
            Spacer()
            stat(s.average.map { String(format: "%.1f", $0) } ?? "–", "Ø")
            stat("\(s.s180 ?? 0)", "180")
            stat(s.highCheckout.map(String.init) ?? "–", "HC")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.headline).monospacedDigit()
            Text(title).font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .frame(width: 52)
    }
}

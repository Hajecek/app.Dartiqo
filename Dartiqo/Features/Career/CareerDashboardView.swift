import SwiftUI

/// Přehled kariéry: herní datum, rozhodnutí, zápasy a posun času. Vše řídí server.
struct CareerDashboardView: View {
    let careerID: String
    @Environment(\.openURL) private var openURL
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var state: CareerState?
    @State private var busy = false
    @State private var error: String?
    @State private var playing: Int?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let state {
                    header(state)
                    if state.career.gameStatus == "in_match", let match = state.activeMatchId {
                        resumeCard(match)
                    } else if let decision = state.pendingDecision {
                        decisionCard(decision, state: state)
                    }
                    if let error {
                        Text(error).font(.footnote).foregroundStyle(.red)
                            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    }
                    statsCard(state)
                    upcomingCard(state)
                    Button {
                        if let url = URL(string: account.serverURL + "/app/career/" + careerID) { openURL(url) }
                    } label: {
                        Label("Žebříčky, hráči, finance a trénink na webu", systemImage: "safari")
                            .font(.footnote)
                    }
                    .padding(.top, 4)
                } else if let error {
                    ContentUnavailableView("Kariéru se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                } else {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 300)
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle(state?.career.name ?? "Kariéra")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
        .fullScreenCover(item: Binding(get: { playing.map(PlayingMatch.init) }, set: { playing = $0?.id })) { item in
            CareerMatchView(careerID: careerID, matchID: item.id) {
                playing = nil
                Task { await reload() }
            }
        }
    }

    // MARK: Části

    private func header(_ s: CareerState) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(spacing: 0) {
                Text(weekday(s.career.currentGameDate)).font(.caption.weight(.semibold))
                Text(day(s.career.currentGameDate)).font(.system(size: 48, weight: .bold, design: .rounded)).monospacedDigit()
                Text(monthYear(s.career.currentGameDate)).font(.caption.weight(.semibold))
            }
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: "Sezóna \(s.career.currentSeason)").font(.subheadline).foregroundStyle(.secondary)
                if let p = s.player {
                    Text("\(p.firstName) \(p.lastName)").font(.title3.weight(.bold)).lineLimit(1)
                    Text(p.tourCard.holder ? "Tour Card do \(p.tourCard.validUntilSeason ?? s.career.currentSeason)" : CareerText.level(s.career.startLevel))
                        .font(.footnote).foregroundStyle(p.tourCard.holder ? Theme.accent : .secondary)
                }
                if s.pendingDecision == nil && s.career.gameStatus == "idle" {
                    HStack {
                        Button {
                            Task { await advance("next_event") }
                        } label: {
                            Label("Pokračovat", systemImage: "arrow.right").font(.headline)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accentFill)
                        .foregroundStyle(Theme.onAccent)
                        Menu {
                            Button("O jeden den") { Task { await advance("day") } }
                            Button("K nejbližšímu turnaji") { Task { await advance("next_tournament") } }
                        } label: {
                            Image(systemName: "clock.arrow.circlepath").padding(8)
                        }
                        .accessibilityLabel("Další posun času")
                    }
                    .disabled(busy)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func decisionCard(_ d: CareerState.Decision, state: CareerState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title(for: d.type) + " · " + CareerText.date(d.date, year: false))
                .font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
            Text(d.tournament?.name ?? d.title).font(.title3.weight(.bold))
            if let t = d.tournament {
                Text("\(CareerText.tier(t.tier)), \(CareerText.date(t.startDate, year: false))\(t.city.map { ", \($0)" } ?? "")\(t.fieldSize.map { ", \($0) hráčů" } ?? "")")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let m = d.match, let op = m.opponent {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(m.round) proti \(op.name)").font(.subheadline.weight(.semibold))
                    Text("\(op.country ?? "")\(op.oom.map { ", #\($0) PDC OoM" } ?? ""), průměr \(op.average, format: .number.precision(.fractionLength(1))), checkout \(op.checkoutPct, format: .number.precision(.fractionLength(1))) %")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(m.setsToWin > 1 ? "Na \(m.setsToWin) vítězné sety" : "Na \(m.legsToWin) vítězných legů")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 14))
            }
            ViewThatFits(in: .horizontal) {
                HStack { optionButtons(d) }
                VStack(alignment: .leading) { optionButtons(d) }
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.accent.opacity(0.5)))
    }

    @ViewBuilder
    private func optionButtons(_ d: CareerState.Decision) -> some View {
                ForEach(Array(d.options.enumerated()), id: \.element.choice) { index, option in
                    if index == 0 {
                        Button(option.label) { Task { await decide(d, option.choice) } }
                            .lineLimit(1)
                            .buttonStyle(.borderedProminent).tint(Theme.accentFill).foregroundStyle(Theme.onAccent)
                            .disabled(!option.available || busy)
                    } else {
                        Button(option.label) { Task { await decide(d, option.choice) } }
                            .lineLimit(1)
                            .buttonStyle(.bordered)
                            .disabled(!option.available || busy)
                    }
                }
    }

    private func resumeCard(_ match: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Rozehraný zápas").font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
            Text("Pokračuj tam, kde jsi skončil. Každá šipka je uložená.").font(.subheadline)
            Button {
                playing = match
            } label: {
                Label("Pokračovat v zápase", systemImage: "target").font(.headline)
            }
            .buttonStyle(.borderedProminent).tint(Theme.accentFill).foregroundStyle(Theme.onAccent)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func statsCard(_ s: CareerState) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kariéra").font(.headline)
            HStack {
                stat("Zůstatek", CareerText.money(s.finance?.balance ?? 0))
                stat("PDC OoM", s.rankings?["pdc_order_of_merit"].map { "#\($0.position)" } ?? "–")
                stat("ProTour", s.rankings?["protour_order_of_merit"].map { "#\($0.position)" } ?? "–")
            }
            if let a = s.player?.attributes {
                HStack {
                    stat("Průměr", String(format: "%.1f", a.threeDartAverage))
                    stat("Checkout", String(format: "%.1f %%", a.checkoutPct))
                    stat("Forma", "\(a.form)")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func upcomingCard(_ s: CareerState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nadcházející").font(.headline)
            if let t = s.nextTournament {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.name).font(.subheadline.weight(.semibold))
                    Text("\(CareerText.tier(t.tier)), \(CareerText.date(t.startDate))\(t.isSimulated ? ", simulovaný turnaj" : "")")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            ForEach(s.upcomingEvents.prefix(6)) { e in
                HStack {
                    Text(CareerText.date(e.date, year: false)).font(.caption).foregroundStyle(.secondary).frame(width: 76, alignment: .leading)
                    Text(e.title).font(.footnote).lineLimit(1)
                    Spacer()
                    if e.requiresDecision { Image(systemName: "hand.raised.fill").font(.caption2).foregroundStyle(Theme.accent) }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Akce

    private func reload() async {
        guard let api = CareerAPI() else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do {
            state = try await api.state(careerID)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func advance(_ mode: String) async {
        guard let api = CareerAPI(), !busy else { return }
        busy = true
        defer { busy = false }
        do {
            state = try await api.advance(careerID, mode: mode, version: state?.career.stateVersion)
            error = nil
        } catch let e as CareerAPIError where e.status == 409 {
            error = e.message
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func decide(_ d: CareerState.Decision, _ choice: String) async {
        guard let api = CareerAPI(), !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let response = try await api.decide(careerID, event: d.eventId, choice: choice, version: state?.career.stateVersion)
            if let next = response.state { state = next }
            error = nil
            if choice == "play", let match = response.result?.match ?? response.state?.activeMatchId {
                playing = match
            }
        } catch let e as CareerAPIError where e.status == 409 {
            error = e.message
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: Formát

    private func title(for type: String) -> String {
        ["registration": "Registrace", "round": "Zápas v turnaji", "season_end": "Konec sezóny", "tournament_start": "Start turnaje"][type] ?? type
    }

    private func parts(_ value: String) -> (Int, Int, Int)? {
        let p = value.split(separator: "-").compactMap { Int($0) }
        return p.count == 3 ? (p[0], p[1], p[2]) : nil
    }

    private func day(_ value: String) -> String { parts(value).map { "\($0.2)" } ?? value }

    private func monthYear(_ value: String) -> String {
        guard let p = parts(value) else { return "" }
        let months = ["ledna", "února", "března", "dubna", "května", "června", "července", "srpna", "září", "října", "listopadu", "prosince"]
        return "\(months[p.1 - 1]) \(p.0)"
    }

    private func weekday(_ value: String) -> String {
        CareerText.date(value).split(separator: " ").first.map(String.init) ?? ""
    }
}

private struct PlayingMatch: Identifiable {
    let id: Int
}

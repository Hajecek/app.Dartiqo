import SwiftUI

/// Profil hráče světa kariéry: statistiky, atributy, vzájemné zápasy s tebou, žebříčky, poslední zápasy.
struct CareerPlayerView: View {
    let playerID: Int
    @EnvironmentObject private var store: CareerStore
    @State private var detail: CareerPlayerDetail?
    @State private var error: String?

    var body: some View {
        List {
            if let d = detail {
                header(d)
                if d.player.isUser != true, let h2h = d.headToHead { headToHead(h2h) }
                if let a = d.attributes { attributes(a) }
                if let c = d.career { careerStats(c) }
                rankings(d)
                recent(d)
            } else if let error {
                ContentUnavailableView("Hráče se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .readableList()
        .navigationTitle(detail?.player.name ?? "Hráč")
        .navigationBarTitleDisplayMode(.inline)
        .overlay { if detail == nil && error == nil { ProgressView() } }
        .task(id: store.revision) { await load() }
    }

    private func header(_ d: CareerPlayerDetail) -> some View {
        let p = d.player
        return Section {
            HStack(spacing: 14) {
                CareerAvatar(name: p.name, photo: p.photo, isUser: p.isUser == true, size: 76)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "\(p.name) \(CareerText.flag(p.country))").font(.title2.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                    if let nick = p.nickname, !nick.isEmpty {
                        Text("„\(nick)“").font(.subheadline).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 6) {
                        if p.tourCard == true {
                            Label("Tour Card", systemImage: "creditcard.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Theme.accentFill, in: Capsule())
                                .foregroundStyle(Theme.onAccent)
                        }
                        if let age = p.age { Text("\(age) let").font(.caption).foregroundStyle(.secondary) }
                        if let hand = p.hand { Text(hand == "left" ? "levák" : "pravák").font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
            .padding(.vertical, 4)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if p.origin == "generated" {
                    Text("Fiktivní hráč vytvořený hrou, fotku nemá.")
                } else if let route = p.tourCardRoute {
                    Text("Tour Card: \(route)")
                }
                if let credit = d.photo {
                    photoCredit(credit)
                }
            }
        }
    }

    /// Fotka z Wikimedia Commons: autor, licence a odkaz na zdroj (podmínka licence).
    @ViewBuilder
    private func photoCredit(_ c: CareerPlayerDetail.PhotoCredit) -> some View {
        let author = (c.author ?? "neznámý autor").replacingOccurrences(of: ", Wikimedia Commons", with: "")
        let line = Text("Foto: \(author) · \(c.license ?? "volná licence") · Wikimedia Commons")
            .font(.footnote)
        if let page = c.pageUrl.flatMap(URL.init(string:)) {
            Link(destination: page) { line.underline() }
                .tint(.secondary)
                .multilineTextAlignment(.leading)
        } else {
            line
        }
    }

    private func headToHead(_ h: CareerPlayerDetail.HeadToHead) -> some View {
        Section("Vzájemné zápasy s tebou") {
            if h.played == 0 {
                Text("Zatím jste spolu nehráli.").foregroundStyle(.secondary)
            } else {
                HStack {
                    CareerMetric(title: "Výhry", value: "\(h.won)", symbol: "checkmark.circle")
                    CareerMetric(title: "Prohry", value: "\(h.lost)", symbol: "xmark.circle")
                    CareerMetric(title: "Zápasů", value: "\(h.played)", symbol: "number")
                }
            }
        }
    }

    private func attributes(_ a: CareerPlayerDetail.Attributes) -> some View {
        Section {
            Grid(horizontalSpacing: 12, verticalSpacing: 14) {
                GridRow {
                    CareerMetric(title: "Průměr", value: String(format: "%.1f", a.threeDartAverage), symbol: "scope")
                    CareerMetric(title: "Prvních 9", value: a.first9Average.map { String(format: "%.1f", $0) } ?? "–", symbol: "9.circle")
                }
                GridRow {
                    CareerMetric(title: "Checkout", value: String(format: "%.1f %%", a.checkoutPct), symbol: "checkmark.circle")
                    CareerMetric(title: "180 na leg", value: a.perLeg180.map { String(format: "%.2f", $0) } ?? "–", symbol: "flame")
                }
            }
            .padding(.vertical, 4)
            if let real = a.real {
                LabeledContent("Skutečný hráč", value: String(format: "průměr %.1f, checkout %.1f %%", real.threeDartAverage, real.checkoutPct))
            }
            Grid(horizontalSpacing: 16, verticalSpacing: 12) {
                GridRow {
                    CareerMeter(title: "Scoring", value: a.scoring ?? 0)
                    CareerMeter(title: "Zavírání", value: a.finishing ?? 0)
                }
                GridRow {
                    CareerMeter(title: "Stabilita", value: a.consistency ?? 0)
                    CareerMeter(title: "Tlak", value: a.pressure ?? 0)
                }
                GridRow {
                    CareerMeter(title: "Forma", value: a.form ?? 0)
                    CareerMeter(title: "Únava", value: a.fatigue ?? 0, good: false)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Statistiky")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if a.real != nil { Text("Průměry v kariéře jsou přepočtené podle obtížnosti.") }
                if let note = a.sourceNote { Text(note) }
            }
        }
    }

    private func careerStats(_ c: CareerPlayerDetail.CareerStats) -> some View {
        Section("V této kariéře") {
            LabeledContent("Tituly", value: "\(c.titles)")
            LabeledContent("Zápasy", value: c.matches > 0 ? "\(c.won) z \(c.matches) (\(Int((Double(c.won) / Double(c.matches) * 100).rounded())) %)" : "–")
            LabeledContent("Výdělek", value: CareerText.money(c.earnings))
        }
    }

    @ViewBuilder
    private func rankings(_ d: CareerPlayerDetail) -> some View {
        let ranks = (d.rankings?.values ?? [:]).sorted { $0.value.position < $1.value.position }
        if !ranks.isEmpty {
            Section("Žebříčky") {
                ForEach(ranks, id: \.key) { code, r in
                    LabeledContent(CareerText.system(code)) {
                        HStack(spacing: 10) {
                            Text(CareerText.compactMoney(r.amount)).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: "#\(r.position)").font(.headline).monospacedDigit().foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func recent(_ d: CareerPlayerDetail) -> some View {
        if !d.recent.isEmpty {
            Section("Poslední zápasy") {
                ForEach(d.recent) { m in
                    HStack(spacing: 10) {
                        Image(systemName: m.won ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(m.won ? Theme.positive : .red)
                            .accessibilityLabel(m.won ? "Výhra" : "Prohra")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.opponent.map { "proti \($0)" } ?? "–").font(.subheadline).lineLimit(1)
                            Text("\(m.tournament) · \(m.round)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(m.score).font(.subheadline.weight(.semibold)).monospacedDigit()
                            if let avg = m.average { Text(String(format: "Ø %.1f", avg)).font(.caption2).foregroundStyle(.secondary) }
                        }
                    }
                }
            }
        }
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            detail = try await api.player(store.careerID, player: playerID)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

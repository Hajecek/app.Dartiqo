import SwiftUI

/// Tvůj hráč: statistiky, trénink, vybavení, trofeje a rivalové.
struct CareerProfileView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var equipment: [CareerFinance.Equipment] = []
    @State private var achievements: [CareerAchievement] = []
    @State private var rivals: [CareerHistory.Rival] = []
    @State private var focus = "scoring"
    @State private var intensity = "normal"
    @State private var message: (text: String, ok: Bool)?

    private let focuses: [(String, String, String)] = [
        ("scoring", "Scoring", "Trefování trebles a vyšší průměr."),
        ("finishing", "Zavírání", "Double a checkout."),
        ("consistency", "Stabilita", "Méně slabých návštěv."),
        ("mental", "Psychika", "Výkon pod tlakem a v rozhodujících legách."),
        ("rest", "Odpočinek", "Sníží únavu, nic nestojí."),
    ]
    private let intensities: [(String, String, Int)] = [("light", "Lehký", 0), ("normal", "Normální", 40), ("hard", "Tvrdý", 100)]

    var body: some View {
        List {
            if let s = store.state, let p = s.player {
                Section {
                    HStack(spacing: 14) {
                        Text(CareerText.flag(p.country))
                            .font(.system(size: 40))
                            .frame(width: 64, height: 64)
                            .background(.quaternary, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: "\(p.firstName) \(p.lastName)").font(.title2.weight(.bold))
                            if let nick = p.nickname, !nick.isEmpty { Text("„\(nick)“").font(.subheadline).foregroundStyle(.secondary) }
                            Text(verbatim: [p.age.map { "\($0) let" }, p.tourCard.holder ? "Tour Card do \(p.tourCard.validUntilSeason ?? s.career.currentSeason)" : "bez Tour Card"]
                                .compactMap { $0 }.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                stats(p.attributes)
                training(s)
                equipmentSection
                trophies
                rivalsSection
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 200).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Hráč")
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    private func stats(_ a: CareerState.Attributes) -> some View {
        Section("Statistiky") {
            Grid(horizontalSpacing: 12, verticalSpacing: 14) {
                GridRow {
                    CareerMetric(title: "Průměr", value: String(format: "%.1f", a.threeDartAverage), symbol: "scope")
                    CareerMetric(title: "Prvních 9", value: String(format: "%.1f", a.first9Average), symbol: "9.circle")
                    CareerMetric(title: "Checkout", value: String(format: "%.0f %%", a.checkoutPct), symbol: "checkmark.circle")
                }
            }
            .padding(.vertical, 4)
            Grid(horizontalSpacing: 16, verticalSpacing: 12) {
                GridRow {
                    CareerMeter(title: "Scoring", value: a.scoring)
                    CareerMeter(title: "Zavírání", value: a.finishing)
                }
                GridRow {
                    CareerMeter(title: "Stabilita", value: a.consistency)
                    CareerMeter(title: "Tlak", value: a.pressure)
                }
                GridRow {
                    CareerMeter(title: "Psychika", value: a.mental)
                    CareerMeter(title: "Rozhodující leg", value: a.decidingLeg)
                }
                GridRow {
                    CareerMeter(title: "Forma", value: a.form)
                    CareerMeter(title: "Únava", value: a.fatigue, good: false)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func training(_ s: CareerState) -> some View {
        Section {
            Picker("Zaměření", selection: $focus) {
                ForEach(focuses, id: \.0) { Text($0.1).tag($0.0) }
            }
            if focus != "rest" {
                Picker("Intenzita", selection: $intensity) {
                    ForEach(intensities, id: \.0) { key, label, _ in Text(label).tag(key) }
                }
                .pickerStyle(.segmented)
            }
            Button {
                Task { await train() }
            } label: {
                HStack {
                    Label("Trénovat", systemImage: "figure.run")
                    Spacer()
                    Text(cost == 0 ? "zdarma" : CareerText.money(Double(cost))).foregroundStyle(.secondary)
                }
            }
            .disabled(!store.isIdle || store.busy)
            if let message {
                Label(message.text, systemImage: message.ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(message.ok ? Theme.positive : .red)
            }
        } header: {
            Text("Trénink")
        } footer: {
            Text(store.isIdle
                 ? (focuses.first { $0.0 == focus }?.2 ?? "") + " Trénovat jde jednou za herní den, tvrdší trénink víc unaví."
                 : "Trénovat jde, až nic nečeká na rozhodnutí.")
        }
    }

    private var cost: Int { focus == "rest" ? 0 : (intensities.first { $0.0 == intensity }?.2 ?? 0) }

    @ViewBuilder
    private var equipmentSection: some View {
        if !equipment.isEmpty {
            Section("Vybavení") {
                ForEach(equipment) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.subheadline)
                            Text(CareerText.money(item.cost)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if item.owned {
                            Label("Máš", systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold)).foregroundStyle(Theme.positive)
                        } else {
                            Button("Koupit") { Task { await buy(item) } }
                                .buttonStyle(.bordered)
                                .disabled(store.busy)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var trophies: some View {
        Section("Trofeje a milníky") {
            if achievements.isEmpty {
                Text("První výhra, první titul, Tour Card… všechno se tu objeví.").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(achievements) { a in
                HStack(spacing: 12) {
                    Image(systemName: symbol(a.type))
                        .foregroundStyle(Theme.onAccent)
                        .frame(width: 32, height: 32)
                        .background(Theme.accentFill, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(a.title).font(.subheadline.weight(.semibold))
                        Text(verbatim: CareerText.date(a.date) + (a.detail.map { " · \($0)" } ?? ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var rivalsSection: some View {
        if !rivals.isEmpty {
            Section("Rivalové") {
                ForEach(rivals) { r in
                    NavigationLink(value: CareerRoute.player(r.player.id)) {
                        HStack {
                            Text(CareerText.flag(r.player.country))
                            Text(r.player.name)
                            Spacer()
                            Text(verbatim: "\(r.won):\(r.played - r.won)")
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(r.won * 2 >= r.played ? Theme.positive : .red)
                        }
                    }
                }
            }
        }
    }

    private func symbol(_ type: String) -> String {
        switch type {
        case "title", "first_title": "trophy.fill"
        case "major": "crown.fill"
        case "final": "medal.fill"
        case "tour_card": "creditcard.fill"
        case "first_win": "hand.thumbsup.fill"
        default: "star.fill"
        }
    }

    // MARK: Akce

    private func train() async {
        let label = focuses.first { $0.0 == focus }?.1 ?? focus
        let err = await store.perform { api in try await api.train(store.careerID, focus: focus, intensity: focus == "rest" ? "light" : intensity) }
        message = err.map { ($0, false) } ?? ("Trénink \(label.lowercased()) hotový.", true)
    }

    private func buy(_ item: CareerFinance.Equipment) async {
        let err = await store.perform { api in try await api.buyEquipment(store.careerID, item: item.key) }
        message = err.map { ($0, false) } ?? ("Koupeno: \(item.name).", true)
    }

    private func load() async {
        guard let api = store.api else { return }
        async let f = api.finance(store.careerID)
        async let a = api.achievements(store.careerID)
        async let h = api.history(store.careerID)
        if let f = try? await f { equipment = f.equipment }
        if let a = try? await a { achievements = a }
        if let h = try? await h { rivals = h.rivals }
    }
}

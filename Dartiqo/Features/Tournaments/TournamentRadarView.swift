import SwiftUI

/// Tournament Radar: osobní upozornění na nové turnaje a změny podle místa, typu šipek, dnů a startovného.
struct TournamentRadarView: View {
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var radar: TournamentRadar?
    @State private var original: TournamentRadar?
    @State private var error: String?
    @State private var busy = false
    @State private var pickingPlace = false

    private static let days = ["Po", "Út", "St", "Čt", "Pá", "So", "Ne"]

    var body: some View {
        NavigationStack {
            Group {
                if radar != nil {
                    form
                } else if let error {
                    TournamentErrorCard(message: error) { Task { await load() } }.padding()
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Tournament Radar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") { Task { await save() } }
                        .disabled(busy || radar == nil || radar == original)
                }
            }
        }
        .task { await load() }
        .sheet(isPresented: $pickingPlace) {
            SocialLocationPicker(onPick: { place in
                radar?.homeLabel = place.name
                radar?.homeLat = place.lat
                radar?.homeLng = place.lng
                pickingPlace = false
            }, onClose: { pickingPlace = false })
        }
    }

    @ViewBuilder private var form: some View {
        let binding = Binding(get: { radar! }, set: { radar = $0 })
        Form {
            Section {
                Toggle(isOn: binding.enabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Upozorňovat mě").font(.headline)
                        Text("Push, když se objeví turnaj podle tvých přání.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .tint(Theme.accent)
            }
            Section {
                Button {
                    pickingPlace = true
                } label: {
                    HStack {
                        Text("Domovské místo")
                        Spacer()
                        Text(binding.wrappedValue.homeLabel ?? "Nevybráno").foregroundStyle(.secondary)
                    }
                }
                if let here = model.location.coordinate {
                    Button("Použít moji aktuální polohu") {
                        radar?.homeLabel = "Moje poloha"
                        radar?.homeLat = (here.lat * 10_000).rounded() / 10_000
                        radar?.homeLng = (here.lng * 10_000).rounded() / 10_000
                    }
                } else if !model.location.denied {
                    Button("Zjistit moji polohu") { model.location.request() }
                }
                Picker("Okruh", selection: binding.maxDistanceKm) {
                    ForEach(TournamentFilter.radii, id: \.self) { r in
                        Text(r.map { "\($0) km" } ?? "Bez omezení").tag(r)
                    }
                }
                .disabled(binding.wrappedValue.homeLat == nil)
            } header: {
                Text("Kde")
            } footer: {
                Text("Polohu ukládáme zaokrouhlenou na zhruba 10 m a jen kvůli výběru turnajů.")
            }
            Section("Co") {
                Picker("Typ šipek", selection: binding.dartType) {
                    Text("Vše").tag("ALL")
                    Text("STEEL").tag("STEEL")
                    Text("SOFT").tag("SOFT")
                }
                Picker("Startovné do", selection: binding.maxEntryFee) {
                    Text("Bez omezení").tag(Double?.none)
                    ForEach([0.0, 100, 200, 300, 500, 1000], id: \.self) { fee in
                        Text(fee == 0 ? "Zdarma" : "\(Int(fee))").tag(Double?.some(fee))
                    }
                }
                NavigationLink {
                    categories(binding)
                } label: {
                    HStack {
                        Text("Kategorie")
                        Spacer()
                        Text(binding.wrappedValue.categories.isEmpty ? "Všechny" : "\(binding.wrappedValue.categories.count)").foregroundStyle(.secondary)
                    }
                }
            }
            Section {
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { i in
                        let bit = 1 << i
                        let on = binding.wrappedValue.weekdays & bit != 0
                        Button {
                            radar?.weekdays ^= bit
                        } label: {
                            Text(Self.days[i])
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .foregroundStyle(on ? Theme.onAccent : .primary)
                                .background(on ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Color.secondary.opacity(0.15)), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            } header: {
                Text("Dny")
            } footer: {
                Text("Nic nevybráno = všechny dny.")
            }
            Section("Upozornění") {
                Toggle("Nové turnaje", isOn: binding.notifyNew)
                Toggle("Změny a zrušení (uložené a „Jdu“)", isOn: binding.notifyChanges)
                Toggle("Připomenutí den předem", isOn: binding.notifyReminders)
                Toggle("Konec přihlášek", isOn: binding.notifyDeadlines)
                Toggle("Kamarád jde na turnaj", isOn: binding.notifyFriends)
            }
            .tint(Theme.accent)
            Section {
                Picker("Ticho od", selection: Binding(get: { radar?.quietFrom ?? 22 }, set: { radar?.quietFrom = $0 })) {
                    ForEach(0..<24, id: \.self) { Text("\($0):00").tag($0) }
                }
                Picker("Ticho do", selection: Binding(get: { radar?.quietTo ?? 8 }, set: { radar?.quietTo = $0 })) {
                    ForEach(0..<24, id: \.self) { Text("\($0):00").tag($0) }
                }
            } header: {
                Text("Noční klid")
            } footer: {
                Text("V tuhle dobu upozornění počkají do rána.")
            }
            if let error {
                Text(error).foregroundStyle(Theme.negative)
            }
        }
    }

    private func categories(_ binding: Binding<TournamentRadar>) -> some View {
        List(model.meta?.categories ?? []) { c in
            Button {
                if let i = radar?.categories.firstIndex(of: c.key) { radar?.categories.remove(at: i) } else { radar?.categories.append(c.key) }
            } label: {
                HStack {
                    Text(c.label).foregroundStyle(.primary)
                    Spacer()
                    if binding.wrappedValue.categories.contains(c.key) { Image(systemName: "checkmark").foregroundStyle(Theme.accent) }
                }
            }
        }
        .navigationTitle("Kategorie")
    }

    private func load() async {
        guard let api = model.api else { error = "Přihlas se k Dartiqo účtu."; return }
        do {
            let r = try await api.radar()
            radar = r
            original = r
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func save() async {
        guard let api = model.api, let radar else { return }
        busy = true
        defer { busy = false }
        do {
            let r = try await api.saveRadar(radar)
            self.radar = r
            original = r
            error = nil
            if r.enabled { await PushRegistrar.shared?.registerForPushes() }
            await model.loadHome()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// AI Tournament Finder: dotaz běžnou řečí („steel turnaj o víkendu do 50 km“).
struct TournamentFinderView: View {
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var question = ""
    @State private var result: TournamentFinderResult?
    @State private var busy = false
    @State private var error: String?
    @State private var asked = ""

    private let examples = ["Steel turnaj tento víkend do 50 km", "Soft turnaje v Brně v lednu", "Turnaj pro začátečníky se startovným do 200 Kč", "Ženský turnaj na Slovensku"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        TextField("Co hledáš?", text: $question, axis: .vertical)
                            .lineLimit(1...3)
                            .submitLabel(.search)
                            .onSubmit { Task { await find(web: false) } }
                        Button("Hledat", systemImage: "arrow.up.circle.fill") { Task { await find(web: false) } }
                            .labelStyle(.iconOnly)
                            .font(.title)
                            .foregroundStyle(Theme.accent)
                            .disabled(question.trimmingCharacters(in: .whitespaces).count < 3 || busy)
                    }
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    if result == nil && !busy {
                        Text("Zkus třeba").font(.caption).foregroundStyle(.secondary)
                        ForEach(examples, id: \.self) { e in
                            Button(e) { question = e; Task { await find(web: false) } }
                                .font(.subheadline)
                        }
                    }
                    if busy {
                        HStack(spacing: 10) { ProgressView(); Text("Hledám…").foregroundStyle(.secondary) }
                    }
                    if let error { Text(error).foregroundStyle(Theme.negative) }
                    if let r = result { results(r) }
                }
                .padding(16)
            }
            .screen()
            .navigationTitle("AI Tournament Finder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } } }
        }
        .onAppear { if model.location.allowed { model.location.request() } }
    }

    @ViewBuilder private func results(_ r: TournamentFinderResult) -> some View {
        Text(r.total == 0 ? "Nic jsme nenašli." : r.total == 1 ? "1 turnaj" : "\(r.total) turnajů")
            .font(.headline)
        if r.interpretation == "rules" {
            Text("AI teď není dostupná, hledal jsem podle klíčových slov.").font(.caption).foregroundStyle(.secondary)
        }
        if let note = r.web?.note {
            Label(note, systemImage: "globe").font(.caption).foregroundStyle(.secondary)
        }
        ForEach(r.items) { t in
            NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                TournamentRow(tournament: model.current(t))
            }
            .buttonStyle(.plain)
        }
        if r.total == 0 && r.web == nil {
            Button {
                Task { await find(web: true) }
            } label: {
                Label("Zkusit najít na internetu", systemImage: "globe").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            Text("DartRadar projde veřejné weby. Nalezené turnaje se zobrazí až po ověření.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func find(web: Bool) async {
        guard let api = model.api else { return }
        let q = web ? asked : question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 3 else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            result = try await api.finder(q, near: model.location.coordinate, web: web)
            asked = q
        } catch {
            self.error = error.localizedDescription
        }
    }
}

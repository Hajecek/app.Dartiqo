import SwiftUI

/// Career Hub v aplikaci: uložené kariéry a založení nové. Data jsou na serveru (dartiqo_carreer).
struct CareerHomeView: View {
    @EnvironmentObject private var appStore: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var careers: [CareerSummary] = []
    @State private var loading = false
    @State private var error: String?
    @State private var creating = false
    @State private var openCareer: String?

    var body: some View {
        Group {
            if account.user == nil {
                ContentUnavailableView("Kariéra potřebuje účet", systemImage: "person.crop.circle.badge.exclamationmark",
                                       description: Text("Kariéra se ukládá na server Dartiqo. Přihlas se ke svému účtu v Profilu."))
            } else {
                list
            }
        }
        .navigationTitle("Kariéra")
        .fullScreenCover(item: Binding(get: { openCareer.map(OpenCareer.init) }, set: { openCareer = $0?.id })) { item in
            CareerShellView(careerID: item.id)
                .environmentObject(appStore)
                .onDisappear { Task { await load() } }
        }
        .sheet(isPresented: $creating) {
            NavigationStack {
                CareerCreateView { created in
                    creating = false
                    Task {
                        await load()
                        openCareer = created
                    }
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    private var list: some View {
        List {
            Section {
                Button {
                    creating = true
                } label: {
                    Label("Nová kariéra", systemImage: "plus.circle.fill")
                        .font(.headline)
                }
            } footer: {
                Text("Začni jako amatér a probojuj se na profesionální okruh PDC. Herní čas běží jen když hraješ.")
            }
            if let error {
                Section { Text(error).foregroundStyle(.red) }
            }
            if !careers.isEmpty {
                Section("Uložené kariéry") {
                    ForEach(careers) { career in
                        Button { openCareer = career.id } label: { row(career) }
                            .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { careers[$0].id }
                        Task { await delete(ids) }
                    }
                }
            } else if !loading {
                Section {
                    Text("Zatím nemáš žádnou kariéru.").foregroundStyle(.secondary)
                }
            }
        }
        .overlay { if loading && careers.isEmpty { ProgressView() } }
    }

    private func row(_ c: CareerSummary) -> some View {
        HStack(spacing: 14) {
            CareerAvatar(name: "\(c.player?.firstName ?? "") \(c.player?.lastName ?? "")", isUser: true, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(c.name).font(.headline).lineLimit(1)
                Text(verbatim: "\(CareerText.date(c.currentGameDate)) · sezóna \(c.currentSeason)")
                    .font(.subheadline).foregroundStyle(.secondary)
                if c.gameStatus != "idle" {
                    Text(c.gameStatus == "in_match" ? "Rozehraný zápas" : "Čeká na rozhodnutí")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                }
            }
            Spacer()
            if c.player?.tourCard == true {
                Image(systemName: "creditcard.fill").foregroundStyle(Theme.accent).accessibilityLabel("Tour Card")
            }
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }

    private func load() async {
        guard let api = CareerAPI() else { return }
        loading = true
        defer { loading = false }
        do {
            careers = try await api.careers()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func delete(_ ids: [String]) async {
        guard let api = CareerAPI() else { return }
        for id in ids {
            do { try await api.delete(id) } catch { self.error = error.localizedDescription }
        }
        await load()
    }
}

private struct OpenCareer: Identifiable { let id: String }

/// Průvodce založením kariéry (jen v aplikaci).
struct CareerCreateView: View {
    var onCreated: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var draft = CareerDraft()
    @State private var saving = false
    @State private var error: String?

    private let countries: [(String, String)] = [
        ("CZE", "Česko"), ("SVK", "Slovensko"), ("POL", "Polsko"), ("GER", "Německo"), ("AUT", "Rakousko"), ("NED", "Nizozemsko"),
        ("BEL", "Belgie"), ("ENG", "Anglie"), ("SCO", "Skotsko"), ("WAL", "Wales"), ("NIR", "Severní Irsko"), ("IRL", "Irsko"),
        ("HUN", "Maďarsko"), ("SWE", "Švédsko"), ("DEN", "Dánsko"), ("FRA", "Francie"), ("ESP", "Španělsko"), ("ITA", "Itálie"),
        ("USA", "USA"), ("CAN", "Kanada"), ("AUS", "Austrálie"), ("JPN", "Japonsko"),
    ]
    private let levels: [(String, String)] = [
        ("amateur", "Klubové a regionální turnaje, první pokus o Q-School."),
        ("regional", "Regionální okruh, Challenge a Development Tour."),
        ("qschool", "Startuješ před Q-School s cílem získat Tour Card."),
        ("tour_card", "Máš Tour Card na dvě sezóny a hraješ ProTour."),
    ]
    /// Rozpětí průměru pro vlastní odhad: popisek a průměr, se kterým kariéra začne.
    private let ranges: [(String, Double)] = [
        ("do 35", 30), ("35–45", 40), ("45–55", 50), ("55–65", 60), ("65–75", 70), ("75–85", 80), ("85–95", 90), ("95+", 100),
    ]
    @State private var preview: CareerAPI.AbilityPreview?
    @State private var refine = false

    var body: some View {
        Form {
            Section("Hráč") {
                TextField("Jméno", text: $draft.firstName).textContentType(.givenName)
                TextField("Příjmení", text: $draft.lastName).textContentType(.familyName)
                TextField("Přezdívka (nepovinné)", text: $draft.nickname)
                Picker("Národnost", selection: $draft.country) {
                    ForEach(countries, id: \.0) { code, name in Text(name).tag(code) }
                }
                Stepper("Věk: \(draft.age)", value: $draft.age, in: 14...70)
                Picker("Ruka", selection: $draft.hand) {
                    Text("Pravák").tag("right")
                    Text("Levák").tag("left")
                }
                .pickerStyle(.segmented)
            }
            Section {
                Picker("Sezóna", selection: $draft.startSeason) {
                    ForEach(2026...2030, id: \.self) { Text(String($0)).tag($0) }
                }
                ForEach(levels, id: \.0) { key, desc in
                    choiceRow(title: CareerText.level(key), detail: desc, selected: draft.startLevel == key) { draft.startLevel = key }
                }
            } header: { Text("Start kariéry") }
            Section {
                Picker("Zdroj úrovně", selection: $draft.abilityMode) {
                    Text("Z odehraných zápasů").tag("dartiqo_stats")
                    Text("Zvolím sám").tag("custom")
                }
                .pickerStyle(.segmented)
                if draft.abilityMode == "dartiqo_stats" {
                    statsSource
                } else {
                    rangeChooser
                }
            } header: { Text("Tvoje úroveň") }
            Section("Hra") {
                Picker("Obtížnost", selection: $draft.difficulty) {
                    Text("Snadná").tag("easy"); Text("Normální").tag("normal"); Text("Těžká").tag("hard"); Text("Legenda").tag("legend")
                }
                Text(Self.difficultyNote(draft.difficulty))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Picker("Typ kariéry", selection: $draft.careerType) {
                    Text("Realistická").tag("realistic"); Text("Volná (sandbox)").tag("sandbox")
                }
                TextField("Název uložené hry (nepovinné)", text: $draft.name)
            }
            if let error {
                Section { Text(error).foregroundStyle(.red) }
            }
        }
        .navigationTitle("Nová kariéra")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Zrušit") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                if saving { ProgressView() } else {
                    Button("Vytvořit") { Task { await create() } }.disabled(!draft.isValid)
                }
            }
        }
        .onAppear {
            if draft.firstName.isEmpty, let user = account.user {
                draft.firstName = user.first
                draft.lastName = user.last
            }
        }
        .interactiveDismissDisabled(saving)
        .task { await loadPreview() }
        .onChange(of: draft.abilityMode) { _, mode in
            // Bez dost odehraných zápasů zůstává jen vlastní odhad
            if mode == "dartiqo_stats", let preview, !preview.usable { draft.abilityMode = "custom" }
        }
    }

    /// Náhled toho, co se vezme z odehraných zápasů.
    @ViewBuilder private var statsSource: some View {
        if let preview {
            if preview.usable, let avg = preview.average {
                LabeledContent("Z tvých zápasů") {
                    Text("\(preview.matches) zápasů · průměr \(Self.decimal(avg))" + (preview.checkoutPct.map { " · checkout \(Self.decimal($0)) %" } ?? ""))
                }
                Text("Síla soupeřů se nastaví podle tvého průměru hned od začátku.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } else {
            HStack { ProgressView(); Text("Načítám tvoje zápasy…").foregroundStyle(.secondary) }
        }
    }

    /// Vlastní odhad: rozpětí průměru, checkout se dopočítá, ruční úprava je schovaná.
    @ViewBuilder private var rangeChooser: some View {
        if let preview, !preview.usable {
            Label(preview.matches == 0 ? "Zatím nemáš odehrané zápasy, vyber, jak zhruba házíš." : "Máš jen \(preview.matches) \(preview.matches == 1 ? "zápas" : "zápasy"), potřebuješ aspoň \(preview.needed). Vyber, jak zhruba házíš.", systemImage: "info.circle")
                .font(.footnote).foregroundStyle(.secondary)
        }
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(ranges, id: \.0) { label, mid in
                let selected = abs(draft.customAverage - mid) < 0.01
                Button { pick(mid) } label: {
                    Text(label)
                        .font(.subheadline.weight(selected ? .semibold : .regular))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(selected ? .black : .primary)
                        .background(selected ? Theme.brand : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
        Text("Začneš s průměrem \(Self.decimal(draft.customAverage)) a checkoutem \(Self.decimal(draft.customCheckout)) %." + (draft.difficulty == "legend" ? "" : " Po prvních 3 dohraných zápasech se síla soupeřů doladí podle tvých šipek."))
            .font(.footnote).foregroundStyle(.secondary)
        DisclosureGroup("Upřesnit", isExpanded: $refine) {
            LabeledContent("Průměr") { TextField("55", value: $draft.customAverage, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            LabeledContent("Prvních 9") { TextField("60", value: $draft.customFirst9, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            LabeledContent("Checkout %") { TextField("25", value: $draft.customCheckout, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
        }
    }

    private func pick(_ average: Double) {
        draft.customAverage = average
        draft.customFirst9 = (average * 1.06).rounded()
        // Stejný odhad checkoutu jako na serveru (PlayerProfileFactory::checkoutFor)
        draft.customCheckout = max(8, min(45, 8 + (average - 35) * 0.5)).rounded()
    }

    private func loadPreview() async {
        guard preview == nil, let api = CareerAPI() else { return }
        if let p = try? await api.abilityPreview() {
            preview = p
            if !p.usable { draft.abilityMode = "custom" }
        }
    }

    private static func decimal(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }

    private func choiceRow(title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? Theme.accent : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(.primary)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func create() async {
        guard let api = CareerAPI() else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        saving = true
        defer { saving = false }
        do {
            // Stejný klíč při opakování → server nezaloží kariéru dvakrát
            let created = try await api.create(draft)
            onCreated(created.id)
        } catch {
            self.error = error.localizedDescription
        }
    }

    static func difficultyNote(_ difficulty: String) -> String {
        switch difficulty {
        case "easy": "Soupeři hrají o něco slabší průměr než ty."
        case "hard": "Soupeři jsou o kus silnější než ty, nejvýš jako ve skutečném PDC."
        case "legend": "Skutečné průměry PDC."
        default: "Běžný hráč Tour Card hraje zhruba tvůj průměr."
        }
    }
}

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
    private let abilities: [(String, String, String)] = [
        ("dartiqo_stats", "Moje statistiky z Dartiqo", "Průměr, checkout a 180 z tvých dohraných X01 zápasů. Bez aspoň 3 zápasů začneš začátečnickým odhadem."),
        ("beginner", "Začínající hráč", "Průměr kolem 42, checkout 16 %."),
        ("advanced", "Pokročilý hráč", "Průměr kolem 66, checkout 28 %."),
        ("professional", "Profesionál", "Průměr kolem 90, checkout 38 %."),
        ("custom", "Vlastní nastavení", "Zadáš si průměr a checkout sám."),
    ]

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
            Section("Schopnosti") {
                ForEach(abilities, id: \.0) { key, title, desc in
                    choiceRow(title: title, detail: desc, selected: draft.abilityMode == key) { draft.abilityMode = key }
                }
                if draft.abilityMode == "custom" {
                    LabeledContent("Průměr") { TextField("55", value: $draft.customAverage, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    LabeledContent("Prvních 9") { TextField("60", value: $draft.customFirst9, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    LabeledContent("Checkout %") { TextField("25", value: $draft.customCheckout, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                }
            }
            Section("Hra") {
                Picker("Obtížnost", selection: $draft.difficulty) {
                    Text("Snadná").tag("easy"); Text("Normální").tag("normal"); Text("Těžká").tag("hard"); Text("Legenda").tag("legend")
                }
                Text(Self.difficultyNote(draft.difficulty) + (draft.difficulty != "legend" && draft.abilityMode != "dartiqo_stats" ? " Síla soupeřů se doladí podle tvých prvních 3 dohraných zápasů." : ""))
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

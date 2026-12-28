import SwiftUI

/// Career Hub v aplikaci: uložené kariéry a založení nové. Data jsou na serveru (dartiqo_carreer).
struct CareerHomeView: View {
    @EnvironmentObject private var appStore: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var careers: [CareerSummary] = []
    @State private var loading = false
    @State private var error: String?
    @State private var creating = false
    /// Nově založená kariéra: otevře se, až se zavře zakládání.
    @State private var created: String?
    @State private var openCareer: String?

    @State private var pendingDelete: CareerSummary?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                if account.user == nil {
                    placeholder(symbol: "person.crop.circle.badge.exclamationmark",
                                text: "Kariéra se ukládá na server Dartiqo. Přihlas se ke svému účtu v Profilu.")
                        .padding(.top, 22)
                } else {
                    content
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .confirmationDialog("Smazat kariéru?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible, presenting: pendingDelete) { career in
            Button("Smazat \(career.name)", role: .destructive) { Task { await delete([career.id]) } }
        } message: { _ in
            Text("Uložená hra se smaže ze serveru a nejde vrátit.")
        }
        .fullScreenCover(item: Binding(get: { openCareer.map(OpenCareer.init) }, set: { openCareer = $0?.id })) { item in
            CareerShellView(careerID: item.id)
                .environmentObject(appStore)
                .onDisappear { Task { await load() } }
        }
        .steadySheet(isPresented: $creating, onDismiss: {
            guard let id = created else { return }
            created = nil
            Task {
                await load()
                openCareer = id
            }
        }) {
            NavigationStack {
                CareerCreateView { id in
                    created = id
                    creating = false
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kariéra")
                .font(.system(size: 46, weight: .black).width(.expanded))
                .kerning(-1.4)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text("Od amatéra po Tour Card".uppercased())
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.white.opacity(0.42))
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
    }

    @ViewBuilder private var content: some View {
        newCareerCard
            .padding(.horizontal, 20)
            .padding(.top, 22)

        if let error {
            placeholder(symbol: "exclamationmark.triangle.fill", text: error, tint: .red)
                .padding(.top, 14)
        }

        sectionHeader(title: "Uložené kariéry", symbol: "tray.full.fill", count: careers.count)
        if !careers.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(careers.enumerated()), id: \.element.id) { index, career in
                    Button { openCareer = career.id } label: {
                        row(career, last: index == careers.count - 1)
                    }
                    .buttonStyle(CareerRowPressStyle())
                    .contextMenu {
                        Button("Smazat", systemImage: "trash", role: .destructive) { pendingDelete = career }
                    }
                    .accessibilityAction(named: "Smazat") { pendingDelete = career }
                }
            }
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 20)
        } else if loading {
            ProgressView()
                .tint(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
        } else {
            placeholder(symbol: "trophy", text: "Zatím nemáš žádnou kariéru.")
        }
    }

    /// Hlavní akce: žlutá jako ostatní hlavní tlačítka aplikace.
    private var newCareerCard: some View {
        Button { creating = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 48, height: 48)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Nová kariéra")
                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                        .kerning(-0.4)
                        .foregroundStyle(Theme.onAccent)
                    Text("Začni na klubových turnajích a dostaň se mezi profíky.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.onAccent.opacity(0.65))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(CareerTilePressStyle())
        .accessibilityElement(children: .combine)
    }

    private func row(_ c: CareerSummary, last: Bool) -> some View {
        HStack(spacing: 14) {
            CareerAvatar(name: "\(c.player?.firstName ?? "") \(c.player?.lastName ?? "")", isUser: true, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(c.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(verbatim: "\(CareerText.date(c.currentGameDate)) · sezóna \(c.currentSeason)")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if c.gameStatus != "idle" {
                    Text((c.gameStatus == "in_match" ? "Rozehraný zápas" : "Čeká na rozhodnutí").uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .kerning(0.8)
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 8)
                        .frame(height: 20)
                        .background(Theme.brand, in: Capsule())
                        .padding(.top, 3)
                }
            }
            Spacer(minLength: 8)
            if c.player?.tourCard == true {
                Image(systemName: "creditcard.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .accessibilityLabel("Tour Card")
            }
            Image(systemName: "arrowtriangle.right.fill")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            if !last {
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 78)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func sectionHeader(title: String, symbol: String, count: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text(title.uppercased())
                .lineLimit(1)
            Spacer(minLength: 8)
            if count > 0 {
                Text("\(count)").monospacedDigit()
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .kerning(1.2)
        .foregroundStyle(.white.opacity(0.42))
        .padding(.horizontal, 25)
        .padding(.top, 34)
        .padding(.bottom, 12)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func placeholder(symbol: String, text: String, tint: Color = .white.opacity(0.5)) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
        )
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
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

private struct CareerRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.07 : 0))
            .animation(.easeOut(duration: configuration.isPressed ? 0.05 : 0.25), value: configuration.isPressed)
    }
}

private struct CareerTilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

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
        case "hard": "Soupeři jsou o kus silnější než ty."
        case "legend": "Soupeři hrají jako nejlepší profíci."
        default: "Běžný hráč Tour Card hraje zhruba tvůj průměr."
        }
    }
}

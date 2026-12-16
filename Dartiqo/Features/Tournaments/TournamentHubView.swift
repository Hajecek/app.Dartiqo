import SwiftUI

/// Tournament Hub: reálné šipkové turnaje, na které se dá dojet. Objevit, Blízko, Mapa, Kalendář, Uložené, Moje.
struct TournamentHubView: View {
    private let model = TournamentHubModel.shared
    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable {
        case finder, radar, scan, link, manual
        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Group {
                switch model.tab {
                case .discover: TournamentDiscoverTab()
                case .nearby: TournamentNearbyTab()
                case .map: TournamentMapTab()
                case .calendar: TournamentCalendarTab()
                case .saved: TournamentSavedTab()
                case .mine: TournamentMineTab()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .screen()
        .navigationTitle("Turnaje")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("AI Finder", systemImage: "sparkle.magnifyingglass") { sheet = .finder }
                Button("Tournament Radar", systemImage: "dot.radiowaves.left.and.right") { sheet = .radar }
                Menu("Přidat turnaj", systemImage: "plus") {
                    Button("Naskenovat plakát", systemImage: "doc.viewfinder") { sheet = .scan }
                    Button("Vložit odkaz na akci", systemImage: "link") { sheet = .link }
                    Button("Vyplnit ručně", systemImage: "square.and.pencil") { sheet = .manual }
                }
            }
        }
        .sheet(item: $sheet) { item in
            Group {
                switch item {
                case .finder: TournamentFinderView()
                case .radar: TournamentRadarView()
                case .scan: TournamentSubmitView(start: .scan)
                case .link: TournamentSubmitView(start: .link)
                case .manual: TournamentSubmitView(start: .manual)
                }
            }
            
        }
        
        .task { await model.loadMeta() }
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TournamentHubModel.Tab.allCases) { tab in
                    let on = model.tab == tab
                    Button {
                        withAnimation(.snappy) { model.tab = tab }
                    } label: {
                        Label(tab.title, systemImage: tab.symbol)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .foregroundStyle(on ? Theme.onAccent : .primary)
                            .background(on ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Theme.card), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }
}

// MARK: - Seznam s načítáním po stránkách

/// Výsledky hledání podle filtru; další stránka se načte na konci seznamu.
struct TournamentResults: View {
    var filter: TournamentFilter
    var empty: (title: String, subtitle: String) = ("Nic jsme nenašli", "Zkus jiný filtr nebo větší okruh.")
    private let model = TournamentHubModel.shared
    @State private var items: [Tournament] = []
    @State private var total = 0
    @State private var next: Int?
    @State private var loading = false
    @State private var error: String?
    @State private var loaded = false

    var body: some View {
        LazyVStack(spacing: 10) {
            if let error, items.isEmpty {
                TournamentErrorCard(message: error) { Task { await load(reset: true) } }
            } else if loaded && items.isEmpty {
                EmptyCard(title: empty.title, subtitle: empty.subtitle, symbol: "flag.2.crossed")
                    .padding(.top, 24)
            }
            if total > 0 {
                Text(total == 1 ? "1 turnaj" : total < 5 ? "\(total) turnaje" : "\(total) turnajů")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(items) { t in
                NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                    TournamentRow(tournament: model.current(t))
                }
                .buttonStyle(.plain)
                .onAppear {
                    if t.id == items.last?.id, next != nil { Task { await load(reset: false) } }
                }
            }
            if loading {
                ProgressView().padding()
            }
        }
        .task(id: filter) { await load(reset: true) }
    }

    private func load(reset: Bool) async {
        guard let api = model.api, !loading || reset else { return }
        loading = true
        defer { loading = false }
        do {
            let page = try await api.search(filter, offset: reset ? 0 : (next ?? 0))
            if reset { items = page.items } else { items += page.items.filter { n in !items.contains { $0.id == n.id } } }
            total = page.total
            next = page.nextOffset
            error = nil
        } catch is CancellationError {
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            self.error = error.localizedDescription
        }
        loaded = true
    }
}

struct TournamentErrorCard: View {
    var message: String
    var retry: () -> Void
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Zkusit znovu", action: retry)
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .surface()
    }
}

/// Výběr typu šipek: Vše / STEEL / SOFT.
struct TournamentTypePicker: View {
    @Binding var type: TournamentDartType?
    var body: some View {
        Picker("Typ šipek", selection: $type) {
            Text("Vše").tag(TournamentDartType?.none)
            Text("STEEL").tag(TournamentDartType?.some(.steel))
            Text("SOFT").tag(TournamentDartType?.some(.soft))
        }
        .pickerStyle(.segmented)
    }
}

// MARK: - Objevit

struct TournamentDiscoverTab: View {
    private let model = TournamentHubModel.shared
    @State private var filter = TournamentFilter()
    @State private var showFilters = false

    private var searching: Bool { !filter.text.isEmpty || filter.activeCount > 0 }

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Název, město, hospoda…", text: $filter.text)
                            .submitLabel(.search)
                            .autocorrectionDisabled()
                        if !filter.text.isEmpty {
                            Button("Smazat", systemImage: "xmark.circle.fill") { filter.text = "" }
                                .labelStyle(.iconOnly)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Button { showFilters = true } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle\(filter.activeCount > 0 ? ".fill" : "")")
                            .font(.title2)
                            .overlay(alignment: .topTrailing) {
                                if filter.activeCount > 0 {
                                    Text("\(filter.activeCount)")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Theme.onAccent)
                                        .frame(width: 16, height: 16)
                                        .background(Theme.accentFill, in: Circle())
                                        .offset(x: 6, y: -6)
                                }
                            }
                    }
                    .accessibilityLabel("Filtry")
                }
                TournamentTypePicker(type: searching ? $filter.type : $model.dartType)

                if searching {
                    TournamentResults(filter: filter)
                } else {
                    sections
                }
            }
            .padding(16)
        }
        .refreshable { if !searching { await model.loadHome() } }
        .task(id: model.dartType) { await model.loadHome() }
        .onChange(of: model.location.coordinate) { _, _ in Task { await model.loadHome() } }
        .sheet(isPresented: $showFilters) {
            TournamentFilterSheet(filter: $filter)
        }
    }

    @ViewBuilder private var sections: some View {
        if let error = model.homeError, model.home == nil {
            TournamentErrorCard(message: error) { Task { await model.loadHome() } }
        } else if let home = model.home {
            let s = home.sections
            if !home.radarEnabled {
                TournamentRadarPromo()
            }
            strip("Doporučené pro tebe", s.recommended)
            strip("Tento víkend", s.weekend)
            if model.location.coordinate == nil {
                Button { model.location.request() } label: {
                    Label("Ukázat turnaje blízko mě", systemImage: "location.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                strip("Blízko tebe", s.nearby)
            }
            strip("Nově přidané", s.new)
            if !s.upcoming.isEmpty {
                Text("Nadcházející").font(.title3.weight(.bold))
                ForEach(s.upcoming) { t in
                    NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                        TournamentRow(tournament: model.current(t))
                    }
                    .buttonStyle(.plain)
                }
            }
            if s.upcoming.isEmpty && s.weekend.isEmpty && s.new.isEmpty {
                EmptyCard(title: "Zatím tu nejsou turnaje", subtitle: "DartRadar je teprve hledá. Znáš nějaký? Přidej ho přes +.", symbol: "flag.2.crossed")
            }
            Text("Údaje o turnajích pocházejí z veřejných zdrojů. Před cestou si je ověř u pořadatele.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
        }
    }

    @ViewBuilder private func strip(_ title: String, _ items: [Tournament]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.title3.weight(.bold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(items) { t in
                            NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                                TournamentTile(tournament: model.current(t))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollClipDisabled()
            }
        }
    }
}

/// Upoutávka na Tournament Radar (osobní upozornění), dokud ho hráč nezapne.
struct TournamentRadarPromo: View {
    @State private var open = false
    private let model = TournamentHubModel.shared
    var body: some View {
        Button { open = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Theme.brand)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Zapni Tournament Radar").font(.headline).foregroundStyle(.white)
                    Text("Dáme vědět o nových turnajích ve tvém okolí i o změnách.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.5))
            }
            .padding(16)
            .background(HeroCardBackground(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $open) { TournamentRadarView() }
    }
}

// MARK: - Filtry

struct TournamentFilterSheet: View {
    @Binding var filter: TournamentFilter
    var showsWhen = true
    private let model = TournamentHubModel.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Typ šipek") {
                    TournamentTypePicker(type: $filter.type)
                }
                if showsWhen {
                    Section("Kdy") {
                        Picker("Termín", selection: $filter.when) {
                            ForEach(TournamentFilter.When.allCases) { Text($0.title).tag($0) }
                        }
                    }
                }
                Section("Kde") {
                    Picker("Země", selection: $filter.country) {
                        Text("Všechny").tag(String?.none)
                        ForEach(model.meta?.countries ?? [], id: \.code) { Text($0.name).tag(String?.some($0.code)) }
                    }
                    .onChange(of: filter.country) { _, _ in filter.region = nil }
                    if !model.regions(for: filter.country).isEmpty {
                        Picker("Kraj", selection: $filter.region) {
                            Text("Všechny").tag(String?.none)
                            ForEach(model.regions(for: filter.country), id: \.self) { Text($0).tag(String?.some($0)) }
                        }
                    }
                    TextField("Město", text: $filter.city)
                }
                Section("Turnaj") {
                    Picker("Kategorie", selection: $filter.category) {
                        Text("Všechny").tag(String?.none)
                        ForEach(model.meta?.categories ?? []) { Text($0.label).tag(String?.some($0.key)) }
                    }
                    Picker("Startovné do", selection: $filter.maxFee) {
                        Text("Bez omezení").tag(Double?.none)
                        ForEach([0.0, 100, 200, 300, 500, 1000], id: \.self) { fee in
                            Text(fee == 0 ? "Zdarma" : "\(Int(fee)) Kč / €").tag(Double?.some(fee))
                        }
                    }
                    Toggle("Ukázat i zrušené", isOn: $filter.includeCancelled)
                }
                Section {
                    Picker("Řadit", selection: $filter.sort) {
                        Text("Podle data").tag("date")
                        if filter.near != nil { Text("Podle vzdálenosti").tag("distance") }
                        Text("Nově přidané").tag("new")
                    }
                }
            }
            .navigationTitle("Filtry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Vymazat") {
                        let text = filter.text, near = filter.near
                        filter = TournamentFilter()
                        filter.text = text
                        filter.near = near
                    }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Blízko

struct TournamentNearbyTab: View {
    private let model = TournamentHubModel.shared
    @State private var radius: Int? = 50
    @State private var type: TournamentDartType?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TournamentRadiusPicker(radius: $radius)
                TournamentTypePicker(type: $type)
                if let here = model.location.coordinate {
                    TournamentResults(filter: filter(here), empty: ("V okolí nic není", "Zvětši okruh, nebo se podívej na mapu."))
                } else {
                    TournamentLocationPrompt()
                }
            }
            .padding(16)
        }
        .onAppear { if model.location.allowed { model.location.request() } }
    }

    private func filter(_ here: TournamentCoordinate) -> TournamentFilter {
        var f = TournamentFilter()
        f.near = here
        f.radius = radius
        f.type = type
        f.sort = "distance"
        return f
    }
}

struct TournamentRadiusPicker: View {
    @Binding var radius: Int?
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(TournamentFilter.radii, id: \.self) { r in
                    let on = radius == r
                    Button { radius = r } label: {
                        Text(r.map { "\($0) km" } ?? "Bez omezení")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .foregroundStyle(on ? Theme.onAccent : .primary)
                            .background(on ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Theme.card), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .accessibilityLabel("Okruh")
    }
}

struct TournamentLocationPrompt: View {
    private let model = TournamentHubModel.shared
    @Environment(\.openURL) private var openURL
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "location.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.accent)
            Text(model.location.denied ? "Poloha je vypnutá" : "Kde jsi?")
                .font(.headline)
            Text(model.location.denied
                 ? "Turnaje v okolí ukážeme, až v Nastavení povolíš Dartiqo polohu. Bez ní můžeš hledat podle města a kraje."
                 : "Polohu použijeme jen k seřazení turnajů podle vzdálenosti. Neukládáme ji.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if model.location.denied {
                Button("Otevřít Nastavení") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Použít moji polohu") { model.location.request() }
                    .buttonStyle(.borderedProminent)
                if model.location.failed {
                    Text("Polohu se nepodařilo zjistit.").font(.caption).foregroundStyle(Theme.negative)
                }
            }
        }
        .tint(Theme.accent)
        .frame(maxWidth: .infinity)
        .surface()
    }
}

// MARK: - Uložené a Moje

struct TournamentSavedTab: View {
    private let model = TournamentHubModel.shared
    @State private var loaded = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if let error = model.listsError, model.saved.isEmpty {
                    TournamentErrorCard(message: error) { Task { await model.loadSaved() } }
                } else if loaded && model.saved.isEmpty {
                    EmptyCard(title: "Nic uloženého", subtitle: "Turnaj si ulož záložkou v detailu, ať ho tu máš po ruce.", symbol: "bookmark")
                        .padding(.top, 24)
                }
                ForEach(model.saved) { t in
                    NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                        TournamentRow(tournament: model.current(t))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .refreshable { await model.loadSaved() }
        .task { await model.loadSaved(); loaded = true }
    }
}

struct TournamentMineTab: View {
    private let model = TournamentHubModel.shared

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                if let error = model.listsError, model.mine == nil {
                    TournamentErrorCard(message: error) { Task { await model.loadMine() } }
                } else if let mine = model.mine {
                    Text("Jdu nebo mám zájem").font(.title3.weight(.bold))
                    if mine.attending.isEmpty {
                        Text("Zatím nic. V detailu turnaje dej „Jdu“ nebo „Mám zájem“ a kamarádi to uvidí.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(mine.attending) { t in
                        NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                            TournamentRow(tournament: model.current(t))
                        }
                        .buttonStyle(.plain)
                    }
                    if !mine.managed.isEmpty {
                        Text("Spravuji jako pořadatel").font(.title3.weight(.bold)).padding(.top, 8)
                        ForEach(mine.managed) { t in
                            NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                                TournamentRow(tournament: model.current(t))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if !mine.submitted.isEmpty {
                        Text("Navržené mnou").font(.title3.weight(.bold)).padding(.top, 8)
                        ForEach(mine.submitted) { s in
                            submitted(s)
                        }
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                }
            }
            .padding(16)
        }
        .refreshable { await model.loadMine() }
        .task { await model.loadMine() }
    }

    @ViewBuilder private func submitted(_ s: TournamentMine.Submitted) -> some View {
        let row = HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.title).font(.headline)
                Text([s.startDate.flatMap(HubFormat.day).map(HubFormat.shortDay), s.city].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let reason = s.statusReason, s.status == "rejected" {
                    Text(reason).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(Self.submissionStatus(s.status))
                .font(.caption.weight(.bold))
                .foregroundStyle(s.status == "rejected" ? Theme.negative : s.status == "pending_review" ? Theme.warning : Theme.positive)
        }
        .surface()
        if ["published", "verified", "updated", "postponed", "cancelled"].contains(s.status) {
            NavigationLink { TournamentDetailView(id: s.id) } label: { row }.buttonStyle(.plain)
        } else {
            row
        }
    }

    static func submissionStatus(_ status: String) -> String {
        switch status {
        case "pending_review", "discovered", "processing": "Čeká na kontrolu"
        case "rejected": "Zamítnuto"
        case "cancelled": "Zrušeno"
        case "archived": "Proběhlo"
        default: "Zveřejněno"
        }
    }
}

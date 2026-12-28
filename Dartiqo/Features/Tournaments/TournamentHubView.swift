import SwiftUI

/// Tournament Hub: reálné šipkové turnaje, na které se dá dojet. Tři části: Turnaje (seznam podle času),
/// Mapa a Moje (uložené, účast, přidané a spravované).
struct TournamentHubView: View {
    /// V záložce iPadu zůstává lišta aplikace vidět.
    @Environment(\.closeModule) private var closeModule
    private let model = TournamentHubModel.shared
    @State private var sheet: Sheet?
    @State private var searching = false
    @State private var barHeight: CGFloat = 0
    @State private var page = PageShape.last

    enum Sheet: String, Identifiable {
        case finder, radar, scan, link, manual
        var id: String { rawValue }
    }

    var body: some View {
        @Bindable var model = model
        Group {
            switch model.tab {
            case .list: TournamentFeed(searching: $searching, open: { sheet = $0 })
            case .map: TournamentMapTab(page: page).safeAreaPadding(.top, barHeight)
            case .mine: TournamentMineTab()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tracksPage($page)
        // Seznam a Moje: lišta s rozmazaným okrajem, obsah pod ní scrolluje. Mapa: jen plovoucí ovládání, mapa celá ostrá.
        .safeAreaBar(edge: .top) { if model.tab != .map { bar } }
        .overlay(alignment: .top) { if model.tab == .map { bar } }
        .screen()
        .navigationTitle("Turnaje")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(closeModule == nil ? .hidden : .automatic, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("TURNAJE")
                    .font(TournamentStyle.display(19))
                    .kerning(-0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if model.tab == .list {
                    Button(searching ? "Zavřít hledání" : "Hledat", systemImage: searching ? "xmark" : "magnifyingglass") {
                        withAnimation(.snappy) {
                            searching.toggle()
                            if !searching { model.filter.text = "" }
                        }
                    }
                }
                Button("Tournament Radar", systemImage: model.home?.radarEnabled == true ? "dot.radiowaves.left.and.right" : "bell") {
                    sheet = .radar
                }
                Menu("Přidat turnaj", systemImage: "plus") {
                    Button("Naskenovat plakát", systemImage: "doc.viewfinder") { sheet = .scan }
                    Button("Vložit odkaz na akci", systemImage: "link") { sheet = .link }
                    Button("Vyplnit ručně", systemImage: "square.and.pencil") { sheet = .manual }
                }
            }
        }
        .steadySheet(item: $sheet, onDismiss: { Task { await model.loadHome() } }) { item in
            switch item {
            case .finder: TournamentFinderView()
            case .radar: TournamentRadarView()
            case .scan: TournamentSubmitView(start: .scan)
            case .link: TournamentSubmitView(start: .link)
            case .manual: TournamentSubmitView(start: .manual)
            }
        }
        .scrollEdgeEffectHidden(model.tab == .map, for: .top)
        .toolbarBackgroundVisibility(model.tab == .map ? .hidden : .automatic, for: .navigationBar)
        .task {
            await model.loadMeta()
            if model.home == nil { await model.loadHome() }
        }
    }

    private var bar: some View {
        TournamentHubBar(searching: $searching, page: page)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
    }
}

// MARK: - Turnaje (seznam podle času)

struct TournamentFeed: View {
    @Binding var searching: Bool
    var open: (TournamentHubView.Sheet) -> Void

    private let model = TournamentHubModel.shared
    @State private var items: [Tournament] = []
    @State private var next: Int?
    @State private var loading = false
    @State private var loaded = false
    @State private var error: String?
    @State private var page = PageShape.last

    /// Filtr s polohou: vzdálenost se ukáže vždy, okruh platí jen se známou polohou.
    private var effective: TournamentFilter {
        var f = model.filter
        f.near = model.location.coordinate
        return f
    }

    var body: some View {
        @Bindable var model = model
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                if searching, model.filter.text.isEmpty { askAI }
                list
                if loaded, model.home?.radarEnabled == false, !searching {
                    radarCard
                }
                if loaded, !items.isEmpty {
                    Text("Údaje pocházejí z veřejných zdrojů. Před cestou si je ověř u pořadatele.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 4)
                }
            }
            .tournamentPage(page)
            .padding(.top, 6)
            .padding(.bottom, 24)
            .animation(.snappy, value: searching)
        }
        .tracksPage($page)
        .scrollDismissesKeyboard(.immediately)
        .refreshable { await load(reset: true) }
        .task(id: effective) {
            if !effective.text.isEmpty {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
            }
            await load(reset: true)
        }
        .onAppear { if model.location.allowed && model.location.coordinate == nil { model.location.request() } }
    }

    private var askAI: some View {
        Button { open(.finder) } label: {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 32, height: 32)
                    .background(Theme.accentFill, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("Zeptej se AI").font(.subheadline.weight(.semibold))
                    Text("„steel turnaj o víkendu do 50 km“").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                TournamentDisclosure()
            }
            .padding(12)
            .background(TournamentStyle.cell, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    @ViewBuilder private var list: some View {
        if let error, items.isEmpty {
            TournamentErrorCard(message: error) { Task { await load(reset: true) } }
        } else if loaded && items.isEmpty {
            EmptyCard(
                title: model.filter == TournamentFilter() ? "Zatím tu nejsou turnaje" : "Nic jsme nenašli",
                subtitle: model.filter == TournamentFilter()
                    ? "DartRadar je teprve hledá. Znáš nějaký? Přidej ho přes +."
                    : "Zkus jiný filtr nebo větší okruh.",
                symbol: "flag.2.crossed"
            )
            .padding(.top, 32)
        } else if !loaded {
            ProgressView().frame(maxWidth: .infinity).padding(.top, 48)
        }
        ForEach(TournamentTimeline.groups(items, now: .now)) { group in
            VStack(alignment: .leading, spacing: 8) {
                TournamentSectionHeader(title: group.title, trailing: count(group.items.count))
                TournamentGroupCard(columns: page.tournamentColumns) {
                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, t in
                        NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                            // Karta vedle karty má vždy svoje datum
                            TournamentRow(tournament: model.current(t), showsDate: page.tournamentColumns > 1 || group.items.showsDate(at: index))
                        }
                        .buttonStyle(TournamentRowPressStyle())
                        .onAppear {
                            if t.id == items.last?.id, next != nil { Task { await load(reset: false) } }
                        }
                    }
                }
            }
        }
        if loading && loaded {
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 8)
        }
    }

    private var radarCard: some View {
        Button { open(.radar) } label: {
            HStack(spacing: 14) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.headline)
                    .foregroundStyle(Theme.brand)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.08), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tournament Radar").font(.headline).foregroundStyle(.white)
                    Text("Dáme vědět, když se v okolí objeví nový turnaj nebo se nějaký změní.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrowtriangle.right.fill").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
            }
            .padding(16)
            .background(HeroCardBackground(cornerRadius: TournamentStyle.radius))
        }
        .buttonStyle(.plain)
    }

    private func count(_ n: Int) -> String { n == 1 ? "1 turnaj" : n < 5 ? "\(n) turnaje" : "\(n) turnajů" }

    private func load(reset: Bool) async {
        guard let api = model.api else { error = "Přihlas se k Dartiqo účtu, ať vidíš turnaje."; loaded = true; return }
        if loading && !reset { return }
        loading = true
        defer { loading = false }
        do {
            let page = try await api.search(effective, offset: reset ? 0 : (next ?? 0))
            if reset {
                items = page.items
            } else {
                items += page.items.filter { n in !items.contains { $0.id == n.id } }
            }
            next = page.nextOffset
            error = nil
        } catch is CancellationError {
            return
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            self.error = error.localizedDescription
        }
        loaded = true
    }
}

extension PageShape {
    /// Kolik turnajů stojí vedle sebe.
    var tournamentColumns: Int { self == .wide ? 2 : 1 }
}

extension View {
    /// Šířka seznamu turnajů: dvě karty vedle sebe, na výšku jedna v čitelné šířce, telefon beze změny.
    @ViewBuilder
    func tournamentPage(_ page: PageShape, phone: CGFloat = 16) -> some View {
        if WideLayout.usesColumns {
            frame(maxWidth: page == .wide ? 1100 : WideLayout.readable)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
        } else {
            padding(.horizontal, phone)
        }
    }
}

// MARK: - Plovoucí lišta: části, hledání a filtry

/// Skleněná lišta pod navigací: Turnaje · Mapa · Moje, hledání a filtry. Obsah (seznam i mapa) teče pod ní.
struct TournamentHubBar: View {
    @Binding var searching: Bool
    var page = PageShape.phone
    private let model = TournamentHubModel.shared
    @FocusState private var searchFocused: Bool
    @State private var showFilters = false

    /// Filtry mimo čipy (Kdy, Okolí, Typ): ukážou se jako počet na „Filtry“.
    private var otherFilters: Int {
        let f = model.filter
        return f.activeCount - (f.type != nil ? 1 : 0) - (f.radius != nil ? 1 : 0) - (f.when != .any ? 1 : 0)
    }

    private var anyFilter: Bool { model.filter.activeCount > 0 }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 10) {
            TournamentSegments(tab: $model.tab)
                .readableWidth(420)
            if model.tab == .list, searching { searchField.readableWidth(560) }
            if model.tab != .mine { chips }
        }
        // Filtry začínají na hraně karet pod nimi
        .tournamentPage(page)
        .padding(.bottom, 8)
        .animation(.snappy, value: searching)
        .animation(.snappy, value: model.tab)
        .onChange(of: searching) { _, on in searchFocused = on }
        .onChange(of: model.tab) { _, tab in if tab != .list { searching = false } }
        .steadySheet(isPresented: $showFilters) { TournamentFilterSheet(filter: $model.filter) }
    }

    private var searchField: some View {
        @Bindable var model = model
        return HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Název, město, hospoda…", text: $model.filter.text)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !model.filter.text.isEmpty {
                Button("Smazat", systemImage: "xmark.circle.fill") { model.filter.text = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassEffect(.regular.interactive(), in: Capsule())
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var chips: some View {
        @Bindable var model = model
        return ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    Button { showFilters = true } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(otherFilters > 0 ? Theme.onAccent : .primary)
                            .frame(width: 36, height: 36)
                            .glassEffect(otherFilters > 0 ? .regular.tint(Theme.accentFill).interactive() : .regular.interactive(), in: Circle())
                            .overlay(alignment: .topTrailing) {
                                if otherFilters > 0 {
                                    Text("\(otherFilters)")
                                        .font(.caption2.weight(.heavy))
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 16, minHeight: 16)
                                        .background(Color.black, in: Circle())
                                        .offset(x: 3, y: -3)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(otherFilters > 0 ? "Další filtry, aktivní \(otherFilters)" : "Další filtry")
                    if anyFilter {
                        Button {
                            withAnimation(.snappy) {
                                var fresh = TournamentFilter()
                                fresh.text = model.filter.text
                                model.filter = fresh
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .frame(width: 36, height: 36)
                                .glassEffect(.regular.interactive(), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Zrušit filtry")
                        .transition(.scale.combined(with: .opacity))
                    }
                    TournamentWhenMenu(when: $model.filter.when)
                    TournamentRadiusMenu(radius: $model.filter.radius)
                    TournamentTypeMenu(type: $model.filter.type)
                }
                .padding(.vertical, 2)
            }
        }
        .scrollClipDisabled()
        .animation(.snappy, value: anyFilter)
    }
}

/// Přepínač částí Hubu ve stylu aplikace: skleněná kapsle se žlutým výběrem.
struct TournamentSegments: View {
    @Binding var tab: TournamentHubModel.Tab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(TournamentHubModel.Tab.allCases) { t in
                Button {
                    withAnimation(.snappy) { tab = t }
                } label: {
                    Text(t.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(tab == t ? Theme.onAccent : .primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background {
                            if tab == t {
                                Capsule().fill(Theme.accentFill).matchedGeometryEffect(id: "segment", in: ns)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(4)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Část")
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
        .padding(20)
        .background(TournamentStyle.cell, in: RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous))
    }
}

/// Výběr typu šipek: Vše / STEEL / SOFT (ve formulářích).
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

// MARK: - Filtry

struct TournamentFilterSheet: View {
    @Binding var filter: TournamentFilter
    private let model = TournamentHubModel.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Kdy") {
                    Picker("Termín", selection: $filter.when) {
                        ForEach(TournamentFilter.When.allCases) { Text($0.title).tag($0) }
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
            }
            .navigationTitle("Filtry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Vymazat") {
                        var fresh = TournamentFilter()
                        fresh.text = filter.text
                        fresh.type = filter.type
                        fresh.radius = filter.radius
                        fresh.when = filter.when
                        filter = fresh
                    }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Moje

struct TournamentMineTab: View {
    private let model = TournamentHubModel.shared
    @State private var loaded = false
    @State private var page = PageShape.last

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let error = model.listsError, model.mine == nil, model.saved.isEmpty {
                    TournamentErrorCard(message: error) { Task { await load() } }
                } else if !loaded {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 48)
                } else if isEmpty {
                    EmptyCard(title: "Tady budou tvoje turnaje",
                              subtitle: "Ulož si turnaj nebo v detailu dej „Jdu“ a najdeš ho tady.",
                              symbol: "bookmark")
                        .padding(.top, 32)
                } else {
                    let mine = model.mine
                    rows("Jdu nebo mám zájem", mine?.attending ?? [])
                    rows("Uložené", model.saved)
                    rows("Spravuji jako pořadatel", mine?.managed ?? [])
                    if let submitted = mine?.submitted, !submitted.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            TournamentSectionHeader(title: "Přidal jsem")
                            TournamentGroupCard(columns: page.tournamentColumns) {
                                ForEach(submitted) { s in submittedRow(s) }
                            }
                        }
                    }
                }
            }
            .tournamentPage(page)
            .padding(.bottom, 24)
        }
        .tracksPage($page)
        .refreshable { await load() }
        .task { await load() }
    }

    private var isEmpty: Bool {
        guard let mine = model.mine else { return model.saved.isEmpty }
        return model.saved.isEmpty && mine.attending.isEmpty && mine.managed.isEmpty && mine.submitted.isEmpty
    }

    private func load() async {
        async let saved: Void = model.loadSaved()
        async let mine: Void = model.loadMine()
        _ = await (saved, mine)
        loaded = true
    }

    @ViewBuilder private func rows(_ title: String, _ items: [Tournament]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                TournamentSectionHeader(title: title)
                TournamentGroupCard(columns: page.tournamentColumns) {
                    ForEach(items) { t in
                        NavigationLink { TournamentDetailView(id: t.id, preview: t) } label: {
                            TournamentRow(tournament: model.current(t))
                        }
                        .buttonStyle(TournamentRowPressStyle())
                    }
                }
            }
        }
    }

    @ViewBuilder private func submittedRow(_ s: TournamentMine.Submitted) -> some View {
        let color = s.status == "rejected" ? Theme.negative : s.status == "pending_review" ? Theme.warning : Theme.positive
        let row = HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.title).font(.system(size: 16, weight: .semibold)).lineLimit(2)
                Text([s.startDate.flatMap(HubFormat.day).map(HubFormat.shortDay), s.city].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let reason = s.statusReason, s.status == "rejected" {
                    Text(reason).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            TournamentStatusTag(text: Self.submissionStatus(s.status).uppercased(), color: color)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        if ["published", "verified", "updated", "postponed", "cancelled"].contains(s.status) {
            NavigationLink { TournamentDetailView(id: s.id) } label: { row }
                .buttonStyle(TournamentRowPressStyle())
        } else {
            row.accessibilityElement(children: .combine)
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

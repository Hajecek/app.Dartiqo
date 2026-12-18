import SwiftUI

// MARK: - Dres

/// Dres hráče s iniciálami; bez hráče jen obrys s plusem.
struct FantasyJersey: View {
    var name: String?
    var shirt: Color
    var ink: Color
    var width: CGFloat

    var body: some View {
        ZStack {
            if let name {
                FantasyShirt().fill(shirt)
                Text(Self.initials(name))
                    .font(.system(size: width * 0.3, weight: .black).width(.expanded))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.6)
                    .frame(width: width * 0.54)
                    .offset(y: width * 0.05)
            } else {
                FantasyShirt().stroke(ink, style: StrokeStyle(lineWidth: 2, lineJoin: .round, dash: [6, 5]))
                Image(systemName: "plus")
                    .font(.system(size: width * 0.26, weight: .heavy))
                    .foregroundStyle(ink)
                    .offset(y: width * 0.03)
            }
        }
        .lineLimit(1)
        .frame(width: width, height: width * 0.9)
        .accessibilityHidden(true)
    }

    static func initials(_ name: String) -> String {
        let parts = name.split(separator: " ")
        return String([parts.first?.first, parts.count > 1 ? parts.last?.first : nil].compactMap { $0 }).uppercased()
    }

    /// „Michael van Gerwen“ → „van Gerwen“.
    static func surname(_ name: String) -> String {
        let parts = name.split(separator: " ")
        return parts.count > 1 ? parts.dropFirst().joined(separator: " ") : name
    }
}

// MARK: - Rozpočet

extension FantasyMoney {
    /// Orientační částka spočítaná v aplikaci, ve stejném tvaru jako ze serveru („£24.75M“). O uložení rozhoduje server.
    static func estimate(_ amount: Int) -> FantasyMoney {
        let hundredths = abs(amount) / 10_000
        var text = "\(hundredths / 100)"
        if hundredths % 100 != 0 {
            text += "." + (hundredths % 10 == 0 ? "\(hundredths % 100 / 10)" : String(format: "%02d", hundredths % 100))
        }
        return FantasyMoney(amount: amount, display: "\(amount < 0 ? "−" : "")£\(text)M")
    }

    /// Bez znaménka, pro texty „chybí £2M“.
    var unsigned: String { FantasyMoney.estimate(abs(amount)).display }
}

/// Ve výběru hráče: kolik jde utratit právě na tomhle místě, na kolik hráčů to musí vystačit a kdo kolik zabírá.
struct FantasyBudget: View {
    var slot: String
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let lineup = store.lineup
        let open = lineup.filter { $0.playerId == nil }
        let swapping = lineup.contains { $0.slot == slot && $0.playerId != nil }
        if let cash = store.budgetCash, let amount = store.spendable(in: slot) {
            let over = amount.amount < 0
            VStack(spacing: 10) {
                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(over ? "Chybí ti" : swapping ? "Na výměnu máš" : "Na hráče máš")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(over ? amount.unsigned : amount.display)
                            .font(FantasyStyle.display(28))
                            .kerning(-1)
                            .foregroundStyle(over ? .red : .white)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 2) {
                        if open.isEmpty {
                            Text("Sestava plná")
                        } else {
                            Text(Self.openText(open.count))
                            if cash.amount > 0 {
                                Text("průměrně \(FantasyMoney.estimate(cash.amount / open.count / 100_000 * 100_000).display) na hráče")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                FantasyBudgetBar(slot: slot)
            }
            .foregroundStyle(.white)
            .animation(.snappy, value: cash.amount)
            .accessibilityElement(children: .combine)
        }
    }

    static func openText(_ n: Int) -> String {
        n == 1 ? "1 volné místo" : n < 5 ? "\(n) volná místa" : "\(n) volných míst"
    }
}

/// Pruh rozpočtu: díly v barvách kategorií jsou ceny hráčů, zbytek je volná hotovost. `slot` zvýrazní jedno místo.
struct FantasyBudgetBar: View {
    var slot: String?
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let cash = Double(max(store.budgetCash?.amount ?? 0, 0))
        let spent = store.lineup.compactMap { s in s.price.map { (slot: s.slot, amount: Double($0.amount)) } }
        let total = max(spent.reduce(0) { $0 + $1.amount } + cash, 1)
        GeometryReader { geo in
            HStack(spacing: 2) {
                ForEach(spent, id: \.slot) { s in
                    Rectangle().fill(FantasyStyle.categoryColor(s.slot))
                        .opacity(slot == nil || slot == s.slot ? 1 : 0.45)
                        .frame(width: max(geo.size.width * s.amount / total - 2, 0))
                }
                Rectangle().fill(Color.white.opacity(0.16))
            }
        }
        .frame(height: 8)
        .clipShape(Capsule())
        .animation(.snappy, value: cash)
        .accessibilityHidden(true)
    }
}

// MARK: - Výběr hráče

/// Výběr hráče: nahoře celá sestava s cenami a kolik jde na tohle místo utratit, pod ní hráči jedné kategorie.
/// U každého hráče je vidět, kolik po jeho výběru zbude.
/// Je-li místo obsazené, první je současný hráč s volbou kapitána, vicekapitána a role.
/// Klepnutí hráče nasadí a přejde na další volné místo; když žádné nezbývá, list se zavře.
/// Ceny a dostupnost určuje server; cena nad rozpočet je jen upozornění, rozhodne náhled.
struct FantasyPickSheet: View {
    @State var category: FantasyCategory
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var sort = "price_desc"
    @State private var players: [FantasyMarketPlayer] = []
    @State private var loadedCategory: FantasyCategory?
    @State private var failed = false
    @State private var attempt = 0
    @State private var detail: FantasyStore.SlotView?

    private var color: Color { FantasyStyle.categoryColor(category.rawValue) }
    private var current: FantasyStore.SlotView? { store.lineup.first { $0.slot == category.rawValue } }
    /// Nabídka bez hráče, který už na místě je (ten má nahoře vlastní kartu).
    private var offered: [FantasyMarketPlayer] { players.filter { $0.playerId != current?.playerId } }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    if let c = current, let id = c.playerId {
                        currentCard(c, id)
                        Text("Vyměnit za")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 14)
                            .padding(.bottom, 2)
                            .accessibilityAddTraits(.isHeader)
                    }
                    if loadedCategory == category && !offered.isEmpty {
                        ForEach(offered) { row($0) }
                    } else if failed {
                        VStack(spacing: 12) {
                            Text("Hráče se nepodařilo načíst.").foregroundStyle(.secondary)
                            Button("Zkusit znovu") { attempt += 1 }.buttonStyle(.glass)
                        }
                        .padding(.top, 60)
                    } else if loadedCategory == category {
                        Text(query.isEmpty ? (current?.playerId == nil ? "V téhle kategorii teď nikdo nehraje." : "Nikdo další v téhle kategorii není.") : "Nikdo takový tu není. Zkus jiné jméno.")
                            .foregroundStyle(.secondary)
                            .padding(.top, 60)
                    } else {
                        ForEach(0..<6, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.06)).frame(height: 76)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .safeAreaInset(edge: .top, spacing: 0) { head }
            .background(Color.black)
            .navigationTitle(category.name)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Hledat hráče")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Řazení", selection: $sort) {
                            Text("Nejdražší").tag("price_desc")
                            Text("Nejlevnější").tag("price_asc")
                            Text("Nejvíc bodů").tag("points")
                            Text("Podle jména").tag("name")
                        }
                    } label: {
                        Label("Řazení", systemImage: "arrow.up.arrow.down")
                    }
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .sheet(item: $detail) { s in
            // „Vyměnit hráče“ v detailu jen zavře detail, výběr je pod ním
            FantasyPlayerSheet(slot: s, openMarket: {})
                .presentationDetents([.medium, .large])
        }
        .task(id: "\(category.rawValue)|\(sort)|\(query)|\(attempt)") {
            if !query.isEmpty { try? await Task.sleep(for: .milliseconds(300)) }
            await load()
        }
    }

    private var head: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) { ForEach(store.lineup) { chip($0) } }
            FantasyBudget(slot: category.rawValue)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .frame(maxWidth: 700)
        .frame(maxWidth: .infinity)
        .background(Color.black)
    }

    /// Jedno místo sestavy v záhlaví: dres, příjmení a cena; klepnutí na něj přepne nabídku.
    private func chip(_ s: FantasyStore.SlotView) -> some View {
        let on = s.slot == category.rawValue
        let tint = FantasyStyle.categoryColor(s.slot)
        let cat = FantasyCategory(rawValue: s.slot)
        return Button {
            if let cat { query = ""; withAnimation(.snappy) { category = cat } }
        } label: {
            VStack(spacing: 3) {
                FantasyFace(name: s.name, photo: s.photo, color: tint, size: 38)
                    .padding(.bottom, 2)
                Text(s.name.map(FantasyJersey.surname) ?? cat?.name ?? s.slot)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(s.name == nil ? AnyShapeStyle(tint) : AnyShapeStyle(.white))
                Text(s.price?.display ?? "volné")
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            // Bez pevné výšky by se text v záhlaví zbytečně zmenšoval
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(on ? 0.26 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay { if on { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint, lineWidth: 2) } }
        }
        .foregroundStyle(.white)
        .buttonStyle(FantasyPressStyle())
        .accessibilityLabel("\(cat?.name ?? s.slot): \([s.name, s.price?.display].compactMap { $0 }.joined(separator: ", "))\(s.name == nil ? "volné" : "")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Současný hráč místa: cena a prodej, případné varování a volby kapitán / vice / role.
    private func currentCard(_ s: FantasyStore.SlotView, _ id: Int) -> some View {
        let role = store.effectiveRole(id)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                FantasyFace(name: s.name, photo: s.photo, color: color, size: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.name ?? "").font(FantasyStyle.display(20)).kerning(-0.5).minimumScaleFactor(0.6)
                    Text([s.price.map { "cena \($0.display)" }, s.owned.map { "prodej \($0.sellingPrice.display)" } ?? "zatím neuložený"]
                        .compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.secondary).minimumScaleFactor(0.7)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                if s.incoming {
                    Button { withAnimation(.snappy) { store.revert(slot: s.slot) } } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.subheadline.weight(.heavy))
                            .frame(width: 44, height: 44)
                            .background(FantasyStyle.raised, in: Circle())
                    }
                    .accessibilityLabel("Vrátit změnu")
                    .buttonStyle(FantasyPressStyle())
                }
            }
            if let note = FantasyTeamTab.note(s) {
                Label(note, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.orange)
            }
            HStack(spacing: 8) {
                option("Kapitán", "c.circle.fill", on: store.effectiveCaptain == id) { store.setCaptain(id) }
                option("Vice", "v.circle.fill", on: store.effectiveVice == id) { store.setVice(id) }
                option(FantasyText.role(role) ?? "Role", "bolt.fill", on: role != nil) { detail = s }
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(color.opacity(0.5), lineWidth: 1) }
    }

    private func option(_ title: String, _ symbol: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            appStore.tapHaptic(.light)
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(on ? .black : .white)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(on ? Theme.brand : FantasyStyle.raised, in: Capsule())
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func row(_ p: FantasyMarketPlayer) -> some View {
        let reason = Self.blocked(p)
        // Kolik po výběru zbude (záporné = nestačí rozpočet); rozhoduje náhled serveru
        let left = reason == nil ? store.spendable(in: category.rawValue).map { FantasyMoney.estimate($0.amount - p.price.amount) } : nil
        let over = (left?.amount ?? 0) < 0
        return Button { pick(p) } label: {
            HStack(spacing: 14) {
                FantasyFace(name: p.name, photo: p.photo, color: color, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.body.weight(.bold)).minimumScaleFactor(0.8)
                    Text(reason ?? (p.entryStatus == "UNCONFIRMED" ? "Účast nepotvrzená" : p.points.map { "\(FantasyText.points($0)) bodů" } ?? "Zatím bez bodů"))
                        .font(.subheadline)
                        .foregroundStyle(reason != nil ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(p.price.display)
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(over ? .red : .white)
                    if let left {
                        Text(over ? "chybí \(left.unsigned)" : "zbude \(left.display)")
                            .font(.footnote.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(over ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                    }
                }
                .fixedSize()
            }
            .lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 76)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .opacity(reason != nil ? 0.5 : 1)
        }
        .buttonStyle(FantasyPressStyle())
        .disabled(reason != nil)
        .accessibilityElement(children: .combine)
    }

    /// Proč hráče nejde nasadit (stav určuje server). Nepotvrzenou účast vybrat jde.
    static func blocked(_ p: FantasyMarketPlayer) -> String? {
        if p.rotation?.blocked == true { return "Odpočívá" }
        if p.entryStatus != "CONFIRMED" && p.entryStatus != "UNCONFIRMED" { return FantasyText.entryShort(p.entryStatus) }
        return nil
    }

    private func pick(_ p: FantasyMarketPlayer) {
        appStore.tapHaptic(.medium)
        withAnimation(.snappy) { store.pick(p) }
        let next = store.lineup.first { $0.playerId == nil }.flatMap { FantasyCategory(rawValue: $0.slot) }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            if let next { query = ""; withAnimation(.snappy) { category = next } } else { dismiss() }
        }
    }

    private func load() async {
        guard !Task.isCancelled, let id = store.team?.gameweek?.id, let backend = store.backend else { return }
        let wanted = category
        failed = false
        do {
            let page = try await backend.gameweekPlayers(id, category: wanted.rawValue, query: query, sort: sort, page: 1)
            guard !Task.isCancelled else { return }
            players = page.players
            loadedCategory = wanted
        } catch {
            if !Task.isCancelled { players = []; failed = true }
        }
    }
}

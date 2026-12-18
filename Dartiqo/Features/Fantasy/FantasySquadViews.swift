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

// MARK: - Sestava z karet

/// Pět hráčských karet: dvě nejsilnější kategorie nahoře ve větším, tři další pod nimi.
/// Obsazená karta je celá v barvě kategorie, volné místo je tmavé s obrysem dresu.
struct FantasySquad: View {
    var slots: [FantasyStageSlot]
    var onTap: (FantasyStageSlot) -> Void

    var body: some View {
        VStack(spacing: 10) {
            row(Array(slots.prefix(2)), height: 184, jersey: 92)
            row(Array(slots.dropFirst(2)), height: 150, jersey: 68)
        }
    }

    private func row(_ items: [FantasyStageSlot], height: CGFloat, jersey: CGFloat) -> some View {
        HStack(spacing: 10) {
            ForEach(items) { s in
                FantasySquadCard(slot: s, jersey: jersey, height: height) { onTap(s) }
            }
        }
    }
}

private struct FantasySquadCard: View {
    var slot: FantasyStageSlot
    var jersey: CGFloat
    var height: CGFloat
    var action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var filled: Bool { slot.playerId != nil }
    private var color: Color { FantasyStyle.categoryColor(slot.slot) }
    private var category: String { FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                FantasyJersey(name: slot.name, shirt: .black, ink: color, width: jersey)
                Spacer(minLength: 6)
                Text(slot.name.map(FantasyJersey.surname) ?? category)
                    .font(.system(size: jersey > 80 ? 19 : 15, weight: .heavy).width(.expanded))
                    .foregroundStyle(filled ? .black : .white)
                Text(filled ? slot.value ?? "" : "Vybrat")
                    .font(.system(size: jersey > 80 ? 15 : 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(filled ? .black.opacity(0.65) : color)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 10)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(filled ? AnyShapeStyle(color) : AnyShapeStyle(Color.white.opacity(0.08)),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .topLeading) { badges.padding(10) }
            // Nový hráč: karta krátce poskočí
            .phaseAnimator([1.0, reduceMotion ? 1.0 : 1.05, 1.0], trigger: slot.playerId) { view, scale in
                view.scaleEffect(scale)
            } animation: { _ in .snappy(duration: 0.18) }
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
    }

    private var badges: some View {
        HStack(spacing: 4) {
            if slot.captain { badge(Text("C"), fill: .black, ink: .white) }
            if slot.vice { badge(Text("V"), fill: .black.opacity(0.22), ink: .black) }
            if slot.role { badge(Image(systemName: "bolt.fill"), fill: .black.opacity(0.22), ink: .black) }
            Spacer(minLength: 0)
            if slot.warning { badge(Image(systemName: "exclamationmark"), fill: .red, ink: .white) }
        }
    }

    private func badge(_ content: some View, fill: Color, ink: Color) -> some View {
        content
            .font(.system(size: 12, weight: .black))
            .foregroundStyle(ink)
            .frame(width: 24, height: 24)
            .background(fill, in: Circle())
    }

    private var spoken: String {
        guard let name = slot.name else { return "\(category): volné místo, vybrat hráče" }
        var parts = [category, name]
        if let v = slot.value { parts.append(v) }
        if slot.captain { parts.append("kapitán") }
        if slot.vice { parts.append("vicekapitán") }
        if slot.warning { parts.append("vyžaduje pozornost") }
        if slot.incoming { parts.append("neuložená změna") }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Rozpočet

/// Kolik z rozpočtu zabírá který hráč a kolik zbývá. Částky jsou ze serveru, pruh je jen poměr.
struct FantasyBudgetBar: View {
    var lineup: [FantasyStore.SlotView]
    var cash: FantasyMoney

    var body: some View {
        let spent = lineup.compactMap { s in s.price.map { (slot: s.slot, amount: Double($0.amount)) } }
        let total = max(spent.reduce(0) { $0 + $1.amount } + Double(max(cash.amount, 0)), 1)
        VStack(spacing: 8) {
            HStack {
                Text("Rozpočet").foregroundStyle(.secondary)
                Spacer()
                Text(cash.amount < 0 ? "chybí \(cash.display.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "−", with: ""))" : "zbývá \(cash.display)")
                    .monospacedDigit()
                    .foregroundStyle(cash.amount < 0 ? .red : .white)
                    .contentTransition(.numericText())
            }
            .font(.subheadline.weight(.semibold))
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(spent, id: \.slot) { s in
                        Rectangle().fill(FantasyStyle.categoryColor(s.slot))
                            .frame(width: max(geo.size.width * s.amount / total - 2, 0))
                    }
                    Rectangle().fill(Color.white.opacity(0.14))
                }
            }
            .frame(height: 10)
            .clipShape(Capsule())
            .animation(.snappy, value: cash.amount)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Výběr hráče

/// Výběr hráče: nahoře pětice dresů (kde jsem a co chybí), pod ní hráči jedné kategorie.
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

    private var color: Color { FantasyStyle.categoryColor(category.rawValue) }
    private var current: FantasyStore.SlotView? { store.lineup.first { $0.slot == category.rawValue } }
    private var cash: FantasyMoney? { store.preview?.preview.cashAfter ?? store.team?.finance.cash }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    if loadedCategory == category && !players.isEmpty {
                        ForEach(players) { row($0) }
                    } else if failed {
                        VStack(spacing: 12) {
                            Text("Hráče se nepodařilo načíst.").foregroundStyle(.secondary)
                            Button("Zkusit znovu") { attempt += 1 }.buttonStyle(.glass)
                        }
                        .padding(.top, 60)
                    } else if loadedCategory == category {
                        Text(query.isEmpty ? "V téhle kategorii teď nikdo nehraje." : "Nikdo takový tu není. Zkus jiné jméno.")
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
        .task(id: "\(category.rawValue)|\(sort)|\(query)|\(attempt)") {
            if !query.isEmpty { try? await Task.sleep(for: .milliseconds(300)) }
            await load()
        }
    }

    private var head: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(store.lineup) { s in
                    let on = s.slot == category.rawValue
                    let tint = FantasyStyle.categoryColor(s.slot)
                    let filled = s.playerId != nil
                    Button {
                        if let c = FantasyCategory(rawValue: s.slot) { query = ""; withAnimation(.snappy) { category = c } }
                    } label: {
                        FantasyJersey(name: s.name, shirt: tint, ink: filled ? .black : tint, width: 40)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(tint.opacity(on ? 0.28 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay { if on { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint, lineWidth: 2) } }
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityLabel("\(FantasyCategory(rawValue: s.slot)?.name ?? s.slot): \(s.name ?? "volné")")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            if let cash { FantasyBudgetBar(lineup: store.lineup, cash: cash) }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .frame(maxWidth: 700)
        .frame(maxWidth: .infinity)
        .background(Color.black)
    }

    private func row(_ p: FantasyMarketPlayer) -> some View {
        let on = current?.playerId == p.playerId
        let reason = Self.blocked(p)
        let over = !on && reason == nil && isOverBudget(p)
        return Button { pick(p) } label: {
            HStack(spacing: 14) {
                FantasyJersey(name: p.name, shirt: on ? .black : color, ink: on ? color : .black, width: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.body.weight(.bold)).minimumScaleFactor(0.8)
                    Text(reason ?? (p.entryStatus == "UNCONFIRMED" ? "Účast nepotvrzená" : p.points.map { "\(FantasyText.points($0)) bodů" } ?? "Zatím bez bodů"))
                        .font(.subheadline)
                        .foregroundStyle(reason != nil ? AnyShapeStyle(.orange) : on ? AnyShapeStyle(.black.opacity(0.65)) : AnyShapeStyle(.secondary))
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(p.price.display)
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(over ? .red : on ? .black : .white)
                    if over { Text("Nad rozpočet").font(.caption.weight(.semibold)).foregroundStyle(.red) }
                    if on { Text("V sestavě").font(.caption.weight(.semibold)).foregroundStyle(.black.opacity(0.65)) }
                }
                .fixedSize()
            }
            .lineLimit(1)
            .foregroundStyle(on ? .black : .white)
            .padding(.horizontal, 14)
            .frame(height: 76)
            .background(on ? AnyShapeStyle(color) : AnyShapeStyle(Color.white.opacity(0.08)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .opacity(reason != nil && !on ? 0.5 : 1)
        }
        .buttonStyle(FantasyPressStyle())
        .disabled(reason != nil || on)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Proč hráče nejde nasadit (stav určuje server). Nepotvrzenou účast vybrat jde.
    static func blocked(_ p: FantasyMarketPlayer) -> String? {
        if p.rotation?.blocked == true { return "Odpočívá" }
        if p.entryStatus != "CONFIRMED" && p.entryStatus != "UNCONFIRMED" { return FantasyText.entryShort(p.entryStatus) }
        return nil
    }

    /// Orientačně: zbývající hotovost plus to, co uvolní stávající hráč.
    private func isOverBudget(_ p: FantasyMarketPlayer) -> Bool {
        guard let cash else { return false }
        let freed = current?.owned?.sellingPrice.amount ?? current?.price?.amount ?? 0
        return p.price.amount > cash.amount + freed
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

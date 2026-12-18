import SwiftUI

// MARK: - Znaky pozic

/// Dva zkřížené meče (SF Symbols je nemá), jednotkový čtverec.
private struct FantasySwords: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = min(rect.width, rect.height)
        for angle in [Angle.degrees(45), .degrees(-45)] {
            var sword = Path()
            // Čepel se špicí, záštita, rukojeť
            sword.move(to: CGPoint(x: 0, y: -0.62))
            sword.addLine(to: CGPoint(x: 0.085, y: -0.5))
            sword.addLine(to: CGPoint(x: 0.085, y: 0.24))
            sword.addLine(to: CGPoint(x: -0.085, y: 0.24))
            sword.addLine(to: CGPoint(x: -0.085, y: -0.5))
            sword.closeSubpath()
            sword.addRoundedRect(in: CGRect(x: -0.24, y: 0.24, width: 0.48, height: 0.1), cornerSize: CGSize(width: 0.04, height: 0.04))
            sword.addRoundedRect(in: CGRect(x: -0.06, y: 0.34, width: 0.12, height: 0.26), cornerSize: CGSize(width: 0.05, height: 0.05))
            p.addPath(sword, transform: CGAffineTransform(translationX: rect.midX, y: rect.midY).scaledBy(x: s * 0.82, y: s * 0.82).rotated(by: angle.radians))
        }
        return p
    }
}

/// Znak pozice: koruna, blesk, terč, zaměřovač, zkřížené meče.
struct FantasyPositionIcon: View {
    var code: String
    var size: CGFloat = 16

    var body: some View {
        Group {
            switch FantasyPosition(rawValue: code) {
            case .captain: symbol("crown.fill")
            case .power: symbol("bolt.fill")
            case .finisher: symbol("target")
            case .sniper: symbol("scope")
            case .warrior: FantasySwords().frame(width: size * 1.1, height: size * 1.1)
            case nil: symbol("person.fill")
            }
        }
        .frame(width: size * 1.25, height: size * 1.25)
        .accessibilityHidden(true)
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: size, weight: .heavy))
    }
}

// MARK: - Rozestavení

/// Tactical Five jako pětiúhelník na terči: Captain nahoře, pod ním Power a Finisher, dole Sniper a Warrior.
/// Klepnutí otevře výběr pro pozici; podržením se karta zvedne a puštěním na jiné se pozice vymění (není to přestup).
struct FantasyTacticalBoard: View {
    var editable: Bool
    var open: (FantasyStore.SlotView) -> Void
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var frames: [String: CGRect] = [:]
    /// Právě přetahovaná karta a posun prstu od místa, kde se zvedla.
    @State private var dragged: String?
    @State private var offset: CGSize = .zero
    @State private var target: String?

    var body: some View {
        let seats = Dictionary(store.lineup.map { ($0.slot, $0) }, uniquingKeysWith: { a, _ in a })
        VStack(spacing: 10) {
            card(.captain, seats).frame(maxWidth: 230)
            HStack(spacing: 10) { card(.power, seats); card(.finisher, seats) }
                .zIndex(dragged == "POWER" || dragged == "FINISHER" ? 1 : 0)
            HStack(spacing: 10) { card(.sniper, seats); card(.warrior, seats) }
                .zIndex(dragged == "SNIPER" || dragged == "WARRIOR" ? 1 : 0)
        }
        .coordinateSpace(.named(Self.space))
        .overlay {
            if editable {
                FantasyBoardTouch(tapped: { p in
                    guard let s = slot(at: p).flatMap({ seats[$0] }) else { return }
                    appStore.tapHaptic(.light)
                    open(s)
                }, began: lift, moved: move, ended: drop)
                .accessibilityHidden(true)
            }
        }
        .padding(10)
        .padding(.vertical, 4)
        .background { FantasyBoardFloor(color: store.clubColor) }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .padding(.horizontal, 10)
    }

    @ViewBuilder private func card(_ p: FantasyPosition, _ seats: [String: FantasyStore.SlotView]) -> some View {
        if let s = seats[p.rawValue] {
            let face = FantasyPositionCard(slot: s, position: p, editable: editable, live: live(s.playerId), targeted: target == p.rawValue)
            let button = Button {
                appStore.tapHaptic(.light)
                open(s)
            } label: { face }
                .buttonStyle(FantasyPressStyle())
                .disabled(!editable && s.playerId == nil)
                .accessibilityHint(editable ? "Otevře výběr hráče a výměnu pozic" : "Otevře detail hráče")
            button
                .scaleEffect(dragged == p.rawValue ? 0.94 : 1)
                .shadow(color: .black.opacity(dragged == p.rawValue ? 0.6 : 0), radius: 18, y: 10)
                .overlay(alignment: .top) { if dragged == p.rawValue { gain } }
                .offset(dragged == p.rawValue ? offset : .zero)
                // Až za posunem: rámeček místa se při tažení nesmí hýbat s kartou, jinak překryje cíl
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { frames[p.rawValue] = $0 }
                .zIndex(dragged == p.rawValue ? 1 : 0)
        }
    }

    private static let space = "fantasy-board"

    /// O kolik se výměnou změní očekávané body (jen když je odhad spolehlivý).
    @ViewBuilder private var gain: some View {
        if let dragged, let target, let d = store.expectedGain(swapping: dragged, target) {
            Text("\(d < 0 ? "−" : "+")\(FantasyText.points(abs(d.rounded()))) b.")
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .foregroundStyle(.black)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(d < 0 ? Color.orange : Theme.positive, in: Capsule())
                .offset(y: -18)
                .allowsHitTesting(false)
        }
    }

    private func slot(at point: CGPoint) -> String? { frames.first { $0.value.contains(point) }?.key }

    private func lift(_ point: CGPoint) {
        guard editable, let from = slot(at: point) else { return }
        appStore.tapHaptic(.medium)
        withAnimation(.snappy(duration: 0.2)) { dragged = from }
    }

    private func move(_ point: CGPoint, _ translation: CGSize) {
        guard let dragged else { return }
        offset = translation
        let over = slot(at: point).flatMap { $0 == dragged ? nil : $0 }
        guard over != target else { return }
        if over != nil { appStore.tapHaptic(.light) }
        withAnimation(.snappy(duration: 0.15)) { target = over }
    }

    private func drop(_ completed: Bool) {
        var pair: (String, String)?
        if completed, let dragged, let target { pair = (dragged, target) }
        if pair != nil { appStore.tapHaptic(.medium) }
        withAnimation(.snappy) {
            if let pair { store.swapPositions(pair.0, pair.1) }
            dragged = nil
            target = nil
            offset = .zero
        }
    }

    /// Body hráče v kole, které se právě hraje.
    private func live(_ id: Int?) -> Double? {
        guard let id, let gw = store.latestRound, ["LOCKED", "IN_PROGRESS", "VERIFYING"].contains(gw.status) else { return nil }
        return store.rounds[gw.id]?.myLineup?.players.first { $0.playerId == id }?.points
    }
}

/// Dotyky nad rozestavením: klepnutí, nebo podržení s tažením. V UIKitu, aby se podržení nehádalo s tlačítkem karty
/// a s posouváním stránky (krátký tah dál posouvá). VoiceOver používá tlačítka pod vrstvou.
private struct FantasyBoardTouch: UIViewRepresentable {
    var tapped: (CGPoint) -> Void
    var began: (CGPoint) -> Void
    var moved: (CGPoint, CGSize) -> Void
    var ended: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap)))
        let hold = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.hold))
        hold.minimumPressDuration = 0.28
        view.addGestureRecognizer(hold)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { context.coordinator.parent = self }

    final class Coordinator: NSObject {
        var parent: FantasyBoardTouch
        private var start: CGPoint = .zero

        init(_ parent: FantasyBoardTouch) { self.parent = parent }

        @objc func tap(_ g: UITapGestureRecognizer) { parent.tapped(g.location(in: g.view)) }

        @objc func hold(_ g: UILongPressGestureRecognizer) {
            let point = g.location(in: g.view)
            switch g.state {
            case .began:
                start = point
                parent.began(point)
            case .changed: parent.moved(point, CGSize(width: point.x - start.x, height: point.y - start.y))
            case .ended: parent.ended(true)
            case .cancelled, .failed: parent.ended(false)
            default: break
            }
        }
    }
}

/// Karta pozice: znak a název, hráč s OVR, cena, vhodnost, hlavní dovednost a očekávané body.
struct FantasyPositionCard: View {
    var slot: FantasyStore.SlotView
    var position: FantasyPosition
    var editable: Bool
    var live: Double?
    var targeted = false

    private var color: Color { FantasyStyle.categoryColor(position.rawValue) }
    private var tactical: FantasyTactical? { slot.tactical }
    private var here: FantasyTactical.Position? { tactical?.positions[position.rawValue] }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                FantasyPositionIcon(code: position.rawValue, size: 13)
                Text(position.name.uppercased()).font(.system(size: 13, weight: .black).width(.expanded)).kerning(-0.2)
                Spacer(minLength: 4)
                if FantasyTeamTab.needsAttention(slot) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(.orange)
                } else if slot.moved || slot.incoming {
                    Image(systemName: slot.incoming ? "plus.circle.fill" : "arrow.left.arrow.right.circle.fill").font(.footnote)
                }
            }
            .foregroundStyle(color)
            .lineLimit(1)
            if slot.playerId == nil { empty } else { filled }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .topLeading)
        .background {
            ZStack {
                shape.fill(Color(white: 0.075))
                shape.fill(LinearGradient(colors: [color.opacity(0.36), color.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
        }
        .overlay { shape.strokeBorder(color.opacity(targeted ? 1 : 0.4), style: StrokeStyle(lineWidth: targeted ? 3 : 1, dash: slot.playerId == nil && !targeted ? [6, 5] : [])) }
        .contentShape(shape)
        .contentShape(.dragPreview, shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: editable ? "plus" : "person.slash")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(editable ? .black : color)
                .frame(width: 44, height: 44)
                .background(editable ? AnyShapeStyle(color) : AnyShapeStyle(color.opacity(0.15)), in: Circle())
            Spacer(minLength: 0)
            Text(editable ? "Vybrat hráče" : "Neobsazeno").font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
            Text(position.effect).font(.footnote).foregroundStyle(.white.opacity(0.7)).lineLimit(2)
        }
    }

    private var filled: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                FantasyFace(name: slot.name, photo: slot.photo, color: color, size: 52)
                Spacer(minLength: 0)
                if let live {
                    number(FantasyText.points(live), "bodů")
                } else {
                    number(tactical?.ovr.map(String.init) ?? "—", tactical?.limitedData == true ? "málo dat" : "OVR")
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(slot.name.map { FantasyJersey.surname($0) } ?? "").font(.system(size: 16, weight: .heavy))
                Text(problem ?? [slot.country, slot.price?.display].compactMap { $0 }.joined(separator: " · "))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(problem == nil ? .white.opacity(0.7) : .orange)
            }
            HStack(spacing: 6) {
                metric(here?.fit.map(String.init), "Vhodnost")
                metric(tactical?.skills[position.skill].map(String.init), position.skill.name)
                metric(here?.expectedPoints.map { FantasyText.points($0.rounded()) }, "Čekáme")
            }
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }

    private func number(_ value: String, _ label: String) -> some View {
        VStack(alignment: .trailing, spacing: -3) {
            Text(value).font(FantasyStyle.display(28)).kerning(-1.2).contentTransition(.numericText())
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.7))
        }
    }

    private func metric(_ value: String?, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value ?? "—").font(.system(size: 15, weight: .heavy).width(.expanded)).monospacedDigit().contentTransition(.numericText())
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Proč hráč v kole nebude bodovat nebo to není jisté.
    private var problem: String? {
        guard let o = slot.owned, FantasyTeamTab.needsAttention(slot) else { return nil }
        return o.rotation?.blocked == true ? "Odpočívá" : FantasyText.entryShort(o.mandatoryTransfer ?? o.entryStatus)
    }

    private var accessibility: String {
        guard let name = slot.name else { return "\(position.name): volné místo. \(position.effect)." }
        return ["\(position.name): \(name)", slot.country, slot.price?.display, tactical?.ovr.map { "celkově \($0)" }, here?.fit.map { "vhodnost \($0)" },
                tactical?.skills[position.skill].map { "\(position.skill.name) \($0)" }, here?.expectedPoints.map { "očekávané body \(FantasyText.points($0))" },
                live.map { "zatím \(FantasyText.points($0)) bodů" }, problem, slot.incoming ? "neuložený" : slot.moved ? "nová pozice" : nil].compactMap { $0 }.joined(separator: ", ")
    }
}

/// Nad sestavou: hodnota týmu, hotovost, přestupy a očekávané body.
struct FantasyTacticalSummary: View {
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let t = store.team
        let cash = store.budgetCash
        let over = (cash?.amount ?? 0) < 0
        let value = store.lineup.reduce(0) { $0 + ($1.price?.amount ?? 0) }
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 8) {
                item(over ? "Chybí" : "Hotovost", over ? cash?.unsigned ?? "—" : cash?.display ?? "—", tint: over ? .red : .white)
                item("Hodnota týmu", FantasyMoney.estimate(value).display)
                item("Přestupy", transfers(t?.transfers))
                item("Čekáme bodů", store.expectedPoints.map { FantasyText.points($0.rounded()) } ?? "—", note: change)
            }
            FantasyBudgetBar()
        }
    }

    /// Posun očekávaných bodů proti uložené sestavě.
    private var change: (String, Color)? {
        guard let d = store.expectedChange, abs(d) >= 0.5 else { return nil }
        return ("\(d > 0 ? "+" : "−")\(FantasyText.points(abs(d).rounded()))", d > 0 ? Theme.positive : .red)
    }

    private func transfers(_ t: FantasyTeam.Transfers?) -> String {
        guard let t else { return "—" }
        if t.initialPhase { return "Volné" }
        let left = store.hasDraft ? store.preview?.preview.freeLeftAfter ?? t.freeLeft : t.freeLeft
        return "\(left) z \(t.freeTotal)"
    }

    private func item(_ label: String, _ value: String, tint: Color = .white, note: (String, Color)? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.system(size: 17, weight: .heavy).width(.expanded)).foregroundStyle(tint).contentTransition(.numericText())
                if let note { Text(note.0).font(.caption2.weight(.heavy)).foregroundStyle(note.1) }
            }
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Výměna pozic

/// Přesun hráče na jinou pozici. U každé je vidět, s kým si místo vymění a co to udělá s očekávanými body.
struct FantasyPositionSwapRow: View {
    var slot: String
    /// Po výměně: nová pozice hráče.
    var onSwap: (String) -> Void = { _ in }
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore

    var body: some View {
        let others = store.lineup.filter { $0.slot != slot }
        VStack(alignment: .leading, spacing: 8) {
            Text("Vyměnit pozici").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(others) { other in
                    let gain = store.expectedGain(swapping: slot, other.slot)
                    let tint = FantasyStyle.categoryColor(other.slot)
                    Button {
                        appStore.tapHaptic(.medium)
                        withAnimation(.snappy) { store.swapPositions(slot, other.slot) }
                        onSwap(other.slot)
                    } label: {
                        VStack(spacing: 3) {
                            FantasyPositionIcon(code: other.slot, size: 15).foregroundStyle(tint)
                            Text(other.name.map { FantasyJersey.surname($0) } ?? "volné").font(.caption2.weight(.semibold))
                            Text(gain.map { abs($0) < 0.5 ? "±0 b." : "\($0 > 0 ? "+" : "−")\(FantasyText.points(abs($0).rounded())) b." } ?? " ")
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle((gain ?? 0) >= 0.5 ? Theme.positive : (gain ?? 0) <= -0.5 ? .red : .white.opacity(0.65))
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityLabel("Přesunout na \(FantasySlot.name(other.slot))\(other.name.map { ", vymění se s \($0)" } ?? "")\(gain.map { ", očekávané body \($0 >= 0 ? "plus" : "minus") \(FantasyText.points(abs($0).rounded()))" } ?? "")")
                }
            }
        }
        .foregroundStyle(.white)
    }
}

// MARK: - Bodování pozic

/// Kolik bodů dává která událost na které pozici. Matici posílá server, zvýrazněné jsou hodnoty nad základ.
struct FantasyScoringSheet: View {
    var gameweekID: Int?
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var scoring: FantasyPositionScoring?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(FantasyPosition.allCases) { p in
                        let color = FantasyStyle.categoryColor(p.rawValue)
                        HStack(alignment: .top, spacing: 14) {
                            FantasyPositionIcon(code: p.rawValue, size: 19).foregroundStyle(.black).frame(width: 42, height: 42).background(color, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name).font(.headline).foregroundStyle(color)
                                Text(p.effect).font(.subheadline.weight(.semibold))
                                Text(p.advice).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let scoring {
                        matrix(scoring).padding(.top, 8)
                        Text("Průměr se počítá jednou za zápas, platí nejvyšší dosažená hranice. Body za průměr, 180 a checkouty se přepočítají na stejnou délku zápasu. Když u zápasu chybí podrobné statistiky, specialisté bodují podle výhry a legů.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if failed {
                        Text("Bodování se nepodařilo načíst.").font(.subheadline).foregroundStyle(.secondary)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                    } else {
                        FantasySkeleton(height: 260)
                    }
                }
                .padding(20)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .foregroundStyle(.white)
            .background(Color.black)
            .navigationTitle("Jak pozice bodují")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Zavřít", systemImage: "xmark") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task { await load() }
    }

    private func matrix(_ s: FantasyPositionScoring) -> some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 0) {
            GridRow {
                Text("Událost").font(.caption.weight(.semibold)).foregroundStyle(.secondary).gridColumnAlignment(.leading)
                ForEach(FantasyPosition.allCases) { p in
                    FantasyPositionIcon(code: p.rawValue, size: 14).foregroundStyle(FantasyStyle.categoryColor(p.rawValue)).frame(width: 34)
                }
            }
            .padding(.vertical, 10)
            ForEach(s.events, id: \.self) { e in
                Divider().overlay(Color.white.opacity(0.08))
                GridRow {
                    Text(FantasyText.event(e)).font(.footnote).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(FantasyPosition.allCases) { p in
                        let v = s.positions[p.rawValue]?[e] ?? s.base[e] ?? 0
                        let up = v > (s.base[e] ?? 0)
                        Text(FantasyText.points(v).replacingOccurrences(of: "-", with: "−"))
                            .font(.footnote.weight(up ? .heavy : .regular)).monospacedDigit()
                            .foregroundStyle(up ? FantasyStyle.categoryColor(p.rawValue) : .white.opacity(0.7))
                            .frame(width: 34)
                    }
                }
                .padding(.vertical, 9)
            }
        }
        .padding(.horizontal, 14)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func load() async {
        failed = false
        do { scoring = try await store.backend?.positionScoring(gameweek: gameweekID) } catch { failed = true }
    }
}

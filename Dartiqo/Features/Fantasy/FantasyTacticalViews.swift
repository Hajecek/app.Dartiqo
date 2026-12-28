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
/// Klepnutí otevře hráče; podržením se zvedne a puštěním na jiné pozici se vymění (není to přestup).
/// Pozice stojí na místě, hráči mezi nimi po výměně přeletí obloukem a dopadnou s kruhem v barvě pozice.
struct FantasyTacticalBoard: View {
    var editable: Bool
    /// Zvětšení hráčů ve velkém okně, 1 = telefon.
    var scale: CGFloat = 1
    var open: (FantasyStore.SlotView) -> Void
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var frames: [String: CGRect] = [:]
    /// Právě přetahovaná karta a posun prstu od místa, kde se zvedla.
    @State private var dragged: String?
    @State private var offset: CGSize = .zero
    @State private var target: String?
    /// Přelet po výměně: odkud hráč na místo letí. `progress` 0 = ještě na starém místě, 1 = doletěl.
    @State private var flights: [String: Flight] = [:]
    @State private var progress: CGFloat = 1
    @State private var landings = 0
    @State private var landed: Set<String> = []
    @State private var played: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Flight {
        var from: CGSize
        var arc: CGFloat
    }

    var body: some View {
        let seats = Dictionary(store.lineup.map { ($0.slot, $0) }, uniquingKeysWith: { a, _ in a })
        VStack(spacing: scale > 1 ? 24 : 8) {
            HStack(alignment: .top, spacing: 0) { card(.captain, seats); card(.power, seats) }
                .padding(.horizontal, scale > 1 ? 34 * scale * 2 : 34)
                .zIndex(dragged == "CAPTAIN" || dragged == "POWER" ? 1 : 0)
            HStack(alignment: .top, spacing: 0) {
                card(.finisher, seats)
                // Prostřední stojí níž, řada tak kopíruje oblouk terče
                card(.sniper, seats).padding(.top, 10 * scale)
                card(.warrior, seats)
            }
            .zIndex(["FINISHER", "SNIPER", "WARRIOR"].contains(dragged) ? 1 : 0)
        }
        .coordinateSpace(.named(Self.space))
        .onChange(of: store.move) { _, move in
            // Výměna odjinud než tažením (detail hráče, rozbor)
            if let move, move.id != played { fly(move) }
        }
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
        .padding(.horizontal, 6)
        .padding(.top, scale > 1 ? 28 : 12)
        .padding(.bottom, scale > 1 ? 24 : 10)
        .background { FantasyBoardFloor(color: store.clubColor) }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 12)
    }

    @ViewBuilder private func card(_ p: FantasyPosition, _ seats: [String: FantasyStore.SlotView]) -> some View {
        if let s = seats[p.rawValue] {
            let face = FantasyPositionCard(slot: s, position: p, editable: editable, live: live(s.playerId), targeted: target == p.rawValue,
                                           carried: dragged == p.rawValue ? offset : nil, flight: flights[p.rawValue].map { ($0.from, $0.arc) }, progress: progress,
                                           landings: landed.contains(p.rawValue) ? landings : 0, scale: scale)
            let button = Button {
                appStore.tapHaptic(.light)
                open(s)
            } label: { face }
                .buttonStyle(FantasyPressStyle())
                .disabled(!editable && s.playerId == nil)
                .accessibilityHint(editable ? "Otevře výběr hráče a výměnu pozic" : "Otevře detail hráče")
            button
                .overlay(alignment: .top) { if dragged == p.rawValue { gain.offset(offset) } }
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
        guard let pair else {
            withAnimation(.snappy) { dragged = nil; target = nil; offset = .zero }
            return
        }
        let finger = offset
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            dragged = nil
            offset = .zero
            store.swapPositions(pair.0, pair.1)
            if let move = store.move { fly(move, dropped: pair.1, finger: finger) }
        }
        withAnimation(.snappy) { target = nil }
    }

    /// Přehraje přesun hráčů. `dropped` je místo, kam dopadl tažený hráč: letí rovně od prstu, ostatní obloukem ze svého místa.
    private func fly(_ move: FantasyStore.Move, dropped: String? = nil, finger: CGSize = .zero) {
        played = move.id
        let occupied = Set(store.lineup.filter { $0.playerId != nil }.map(\.slot))
        var next: [String: Flight] = [:]
        for (to, from) in move.from {
            guard occupied.contains(to), let a = frames[from], let b = frames[to] else { continue }
            var start = CGSize(width: a.midX - b.midX, height: a.midY - b.midY)
            if to == dropped { start.width += finger.width; start.height += finger.height }
            next[to] = Flight(from: start, arc: to == dropped ? 0 : 34)
        }
        landed = Set(next.keys)
        guard !reduceMotion, !next.isEmpty else { landings += 1; return }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { flights = next; progress = 0 }
        Task { @MainActor in
            // Nejdřív snímek, kde jsou všichni ještě na starém místě
            try? await Task.sleep(for: .milliseconds(20))
            guard played == move.id else { return }
            withAnimation(.spring(duration: 0.55, bounce: 0.32)) { progress = 1 }
            try? await Task.sleep(for: .milliseconds(330))
            guard played == move.id else { return }
            appStore.tapHaptic(.heavy)
            landings += 1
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

/// Hráč na pozici: profilovka nebo dres, přes spodek štítek pozice, pod ním jméno a cena (v běžícím kole body).
/// Vhodnost a očekávané body jsou v okně po klepnutí a v rozboru sestavy.
struct FantasyPositionCard: View {
    var slot: FantasyStore.SlotView
    var position: FantasyPosition
    var editable: Bool
    var live: Double?
    var targeted = false
    /// Posun hráče pod prstem; `nil`, když ho nikdo nedrží.
    var carried: CGSize?
    var flight: (from: CGSize, arc: CGFloat)?
    var progress: CGFloat = 1
    /// Zvýší se, když hráč po výměně dopadne.
    var landings = 0
    var scale: CGFloat = 1

    private var color: Color { FantasyStyle.categoryColor(position.rawValue) }
    private var tactical: FantasyTactical? { slot.tactical }
    private var here: FantasyTactical.Position? { tactical?.positions[position.rawValue] }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(spacing: 4) {
            FantasyFace(name: slot.name, photo: slot.photo, color: color, size: 72 * scale)
                .background { if slot.photo != nil { Circle().fill(.black) } }
                .compositingGroup()
                .shadow(color: .black.opacity(0.6), radius: carried == nil ? 8 : 16, y: carried == nil ? 5 : 14)
                .overlay(alignment: .topTrailing) {
                    if FantasyTeamTab.needsAttention(slot) {
                        Image(systemName: "exclamationmark")
                            .font(.system(size: 10 * scale, weight: .black)).foregroundStyle(.black)
                            .frame(width: 20 * scale, height: 20 * scale)
                            .background(Color.orange, in: Circle())
                            .offset(x: 6, y: -2)
                    }
                }
                .scaleEffect(carried == nil ? 1 : 1.12)
                .modifier(FantasyFlight(progress: progress, from: flight?.from ?? .zero, arc: flight?.arc ?? 0))
                .offset(carried ?? .zero)
                .background { FantasyLandingRing(color: color, trigger: landings) }
                .padding(.bottom, 9)
                // Štítek patří místu, ne hráči: při tažení i přeletu zůstává stát
                .overlay(alignment: .bottom) {
                    FantasyCategoryTag(code: position.rawValue)
                        .padding(2)
                        .background(Color(white: 0.06), in: Capsule())
                        .scaleEffect(min(scale, 1.25))
                }
            VStack(spacing: 0) {
                Text(slot.name.map { FantasyJersey.surname($0) } ?? (editable ? "Vybrat hráče" : "Neobsazeno"))
                    .font(.system(size: 15 * min(scale, 1.35), weight: .heavy))
                    .foregroundStyle(slot.name == nil ? color : .white)
                Text(live.map { "\(FantasyText.points($0)) b." } ?? slot.price?.display ?? " ")
                    .font(.system(size: 14 * min(scale, 1.25), weight: .semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(.white)
                if let problem { Text(problem).font(.caption2.weight(.bold)).foregroundStyle(.orange) }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .shadow(color: .black.opacity(0.9), radius: 3)
            .modifier(FantasyFlight(progress: progress, from: flight?.from ?? .zero, arc: flight?.arc ?? 0, label: true))
            .offset(carried ?? .zero)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background { if targeted { shape.fill(color.opacity(0.22)) } }
        .overlay { if targeted { shape.strokeBorder(color, lineWidth: 2) } }
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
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

/// Let hráče na nové místo: po oblouku kolmém na dráhu, uprostřed o kousek větší (jako by se zvedl).
private struct FantasyFlight: ViewModifier, Animatable {
    var progress: CGFloat
    var from: CGSize
    var arc: CGFloat
    /// Jméno letí taky, jen se cestou ztlumí, ať se dvě jména nepřekrývají.
    var label = false

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let length = max(1, hypot(from.width, from.height))
        let lift = sin(.pi * min(1, max(0, progress)))
        content
            .scaleEffect(from == .zero || label ? 1 : 1 + 0.2 * lift)
            .opacity(from == .zero || !label ? 1 : 1 - 0.75 * lift)
            .offset(x: from.width * (1 - progress) - from.height / length * arc * lift,
                    y: from.height * (1 - progress) + from.width / length * arc * lift)
    }
}

/// Kruh, který se při dopadu rozběhne od hráče v barvě pozice.
private struct FantasyLandingRing: View {
    var color: Color
    var trigger: Int

    private struct Frame { var scale: CGFloat = 0.8; var opacity: Double = 0 }

    var body: some View {
        Circle()
            .fill(color.opacity(0.35))
            .overlay { Circle().strokeBorder(color, lineWidth: 3) }
            .keyframeAnimator(initialValue: Frame(), trigger: trigger) { view, f in
                view.scaleEffect(f.scale).opacity(trigger == 0 ? 0 : f.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.scale) { MoveKeyframe(0.8); CubicKeyframe(1.75, duration: 0.6) }
                KeyframeTrack(\.opacity) { MoveKeyframe(0.95); CubicKeyframe(0, duration: 0.6) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Výměna pozic

/// Přesun hráče na jinou pozici. U každé je vidět, s kým si místo vymění a co to udělá s očekávanými body.
struct FantasyPositionSwapRow: View {
    var slot: String
    /// Vyměnit až po zavření listu, ať je přelet na rozestavení vidět.
    var afterDismiss = false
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
                        if afterDismiss {
                            onSwap(other.slot)
                            Task { [store, slot] in
                                try? await Task.sleep(for: .milliseconds(420))
                                store.swapPositions(slot, other.slot)
                            }
                        } else {
                            withAnimation(.snappy) { store.swapPositions(slot, other.slot) }
                            onSwap(other.slot)
                        }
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

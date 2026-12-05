import SwiftUI

/// Živá simulace zápasu: server hází šipky za oba hráče a obrazovka je přehrává jako přenos.
/// V interaktivním režimu se simulace zastaví, když máš zbytek na zavření, a ten hodíš sám.
struct CareerLiveSimView: View {
    let careerID: String
    let matchID: Int
    var onClose: () -> Void

    @State private var match: CareerMatch?
    @State private var board: LiveBoard?
    @State private var darts: [CareerMatch.Thrown] = []
    @State private var shown = 0
    @State private var awaiting = false
    @State private var finished = false
    @State private var working = false
    @State private var instant = false
    @State private var speed: Double = 2
    @State private var error: String?
    @State private var multiplier = 1
    @State private var pop: LivePop?
    @State private var banner: LiveBanner?
    @State private var pulse = 0
    @State private var showStats = false
    @State private var showLog = false
    @State private var paused = false

    private var api: CareerAPI? { CareerAPI() }

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MatchColors.background.ignoresSafeArea())
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                .toolbarBackground(MatchColors.background, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
        }
        .tint(.white)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .animation(.spring(duration: 0.4), value: awaiting)
        .animation(.spring(duration: 0.4), value: finished)
        .sheet(isPresented: $showStats) {
            if let board { statsSheet(board) }
        }
        .sheet(isPresented: $showLog) { logSheet }
        .sensoryFeedback(.impact(weight: .light), trigger: pulse)
        .sensoryFeedback(trigger: banner?.id) { _, _ in banner.map { $0.mine ? .success : .warning } }
        .task { await start() }
    }

    @ViewBuilder private var content: some View {
        if let board {
            VStack(spacing: 6) {
                progressStrip(board)
                scoreboard(board)
                throwStrip(board)
                if awaiting {
                    checkoutPanel(board)
                        .padding(.top, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if finished && !working {
                    resultPanel(board)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    Spacer(minLength: 0)
                    stage
                    Spacer(minLength: 0)
                    footer
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 8)
        } else if let error {
            VStack(spacing: 16) {
                ContentUnavailableView("Simulace se nepodařila", systemImage: "exclamationmark.triangle", description: Text(error))
                Button("Zavřít", action: onClose).buttonStyle(.borderedProminent).tint(Theme.brand).foregroundStyle(.black)
            }
        } else {
            VStack(spacing: 14) {
                ProgressView().tint(.white)
                Text("Hráči se rozhazují…").font(.subheadline).foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    // MARK: Lišta

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .cancellationAction) {
            Button(action: onClose) { Image(systemName: "xmark") }
                .accessibilityLabel("Zavřít simulaci")
            if !finished && !awaiting {
                Button { paused.toggle() } label: { Image(systemName: paused ? "play.fill" : "pause.fill") }
                    .accessibilityLabel(paused ? "Pokračovat v simulaci" : "Pozastavit simulaci")
            }
        }
        ToolbarItem(placement: .principal) {
            VStack(spacing: 0) {
                Text(match?.tournament ?? "Simulace")
                    .font(.headline)
                    .lineLimit(1)
                if let round = match?.round {
                    Text(round)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { showLog = true } label: { Image(systemName: "list.bullet") }
                .accessibilityLabel("Historie zápasu")
            Menu {
                Picker("Rychlost simulace", selection: $speed) {
                    Text("Pomalu").tag(1.0)
                    Text("Normálně").tag(2.0)
                    Text("Rychle").tag(4.0)
                }
            } label: { Image(systemName: "gearshape") }
                .accessibilityLabel("Nastavení simulace")
        }
    }

    // MARK: Skóre jako v zápase

    /// Stav zápasu: kdo hází, sety a legy. Stejná skleněná lišta jako v aplikaci.
    private func progressStrip(_ b: LiveBoard) -> some View {
        Button {
            showStats = true
        } label: {
            HStack(spacing: 0) {
                Text(turnCaption(b))
                    .font(AppFont.caption(12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity)
                if b.setsToWin > 1 {
                    progressDivider
                    progressScore(b, title: "Sety", values: b.sets, total: b.setsToWin)
                }
                progressDivider
                progressScore(b, title: "Legy", values: b.legs, total: b.legsToWin)
                Image(systemName: "chevron.down")
                    .font(AppFont.caption(10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.leading, 6)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 36)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func turnCaption(_ b: LiveBoard) -> String {
        let leg = b.setsToWin > 1 ? "Set \(b.setNo) · Leg \(b.legNo)" : "Leg \(b.legNo)"
        if finished { return "Konec zápasu" }
        if awaiting { return "\(leg) · Tvůj hod" }
        guard let t = b.toThrow else { return leg }
        return "\(leg) · " + (t == b.userSlot ? "Hážeš ty" : "Hází \(lastName(b.players[t].name))")
    }

    private var progressDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.18))
            .frame(width: 1, height: 16)
            .padding(.horizontal, 8)
            .accessibilityHidden(true)
    }

    private func progressScore(_ b: LiveBoard, title: String, values: [Int], total: Int) -> some View {
        HStack(spacing: 5) {
            Text(title)
                .font(AppFont.caption(13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.78))
            HStack(spacing: 4) {
                ForEach(values.indices, id: \.self) { i in
                    if i > 0 {
                        Text(":")
                            .font(AppFont.body(15, weight: .bold))
                            .foregroundStyle(.white.opacity(0.38))
                    }
                    Text("\(values[i])")
                        .font(AppFont.body(16, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(isActive(b, i) ? MatchColors.coral : MatchColors.amber)
                        .contentTransition(.numericText(value: Double(values[i])))
                }
            }
            Text("(z \(total))")
                .font(AppFont.caption(12, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.42))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .frame(maxWidth: .infinity)
    }

    private func isActive(_ b: LiveBoard, _ slot: Int) -> Bool {
        !finished && b.toThrow == slot
    }

    /// Karty hráčů: na tahu korálová, druhý oranžová, výřez ukazuje na hráče na tahu.
    private func scoreboard(_ b: LiveBoard) -> some View {
        let active = b.toThrow ?? b.userSlot
        return HStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { slot in
                playerPanel(b, slot: slot)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(ScoreboardBottomCutout(centerX: ScoreboardBottomCutout.centerX(activeIndex: active, columns: 2)))
        .animation(.easeInOut(duration: 0.28), value: active)
    }

    private func playerPanel(_ b: LiveBoard, slot: Int) -> some View {
        let me = slot == b.userSlot
        let active = isActive(b, slot)
        let p = b.players[slot]
        return Button { showStats = true } label: { VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                CareerAvatar(name: p.name, photo: p.photo, isUser: me, size: 22)
                Text(me ? "Ty" : p.name)
                    .font(AppFont.body(14, weight: .semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(verbatim: "\(b.remaining[slot])")
                .font(AppFont.display(awaiting ? 56 : 72, weight: .bold))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(active ? Color.white : MatchColors.ink)
                .contentTransition(.numericText(countsDown: true))
                .frame(maxWidth: .infinity, minHeight: awaiting ? 62 : 80, maxHeight: awaiting ? 62 : 80, alignment: .leading)
            HStack(spacing: 4) {
                Text("Ø")
                    .font(AppFont.caption(12, weight: .heavy))
                    .opacity(0.6)
                Text(b.average(slot).map { String(format: "%.1f", $0) } ?? "—")
                    .font(AppFont.body(15, weight: .bold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(MatchColors.ink.opacity(0.12), in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .foregroundStyle(MatchColors.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(active ? MatchColors.coral : MatchColors.amber)
        .animation(.easeInOut(duration: 0.25), value: active)
        .accessibilityElement(children: .combine)
        .accessibilityValue(active ? "Na tahu" : "")
        .accessibilityHint("Zobrazí statistiky ze zápasu")
    }

    /// Tři sloty aktuálního hodu. Když zavíráš ty, ve volných slotech je cesta k zavření.
    private func throwStrip(_ b: LiveBoard) -> some View {
        let slot = awaiting ? b.userSlot : (b.visitSlot ?? b.toThrow ?? b.userSlot)
        let thrown: [Dart] = b.visitSlot == slot ? b.visit.map { d in
            d.score == 0 ? Dart(0) : Dart(d.segment, d.multiplier)
        } : []
        let route: [Dart] = awaiting
            ? (CheckoutRoute.route(b.remaining[b.userSlot], darts: 3 - thrown.count) ?? []).compactMap(CheckoutRoute.dart)
            : []
        return HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                if i > 0 {
                    Rectangle()
                        .fill(.white.opacity(0.18))
                        .frame(width: 1, height: 36)
                        .padding(.horizontal, 6)
                        .accessibilityHidden(true)
                }
                let filled = thrown.count > i
                ThrowSlotTile(
                    index: i,
                    dart: filled ? thrown[i] : nil,
                    suggestion: filled ? nil : route[safe: i - thrown.count],
                    onGlass: true,
                    plain: true
                )
            }
        }
        .frame(height: awaiting ? 56 : 72)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Aktuální hod")
    }

    /// Střed: velké číslo poslední návštěvy a oznámení legu.
    private var stage: some View {
        ZStack {
            if let banner {
                VStack(spacing: 6) {
                    Text(banner.title)
                        .font(.system(size: 30, weight: .black).width(.expanded))
                        .foregroundStyle(banner.mine ? Theme.brand : .white)
                    Text(banner.detail)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .id(banner.id)
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            } else if let pop {
                Text(pop.text)
                    .font(.system(size: pop.big ? 96 : 72, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(pop.color)
                    .shadow(color: pop.color.opacity(0.45), radius: pop.big ? 26 : 0)
                    .id(pop.id)
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .frame(height: 180)
        .animation(.spring(duration: 0.35, bounce: 0.35), value: pop?.id)
        .animation(.spring(duration: 0.4, bounce: 0.3), value: banner?.id)
    }

    private var footer: some View {
        Button {
            instant = true
        } label: {
            Label(working && shown >= darts.count ? "Simuluji…" : "Přeskočit na konec", systemImage: "forward.end.fill")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
        .disabled(instant)
        .opacity(instant ? 0.5 : 1)
    }

    // MARK: Statistiky

    private func statsSheet(_ b: LiveBoard) -> some View {
        let me = b.userSlot, them = 1 - b.userSlot
        return VStack(spacing: 18) {
            HStack {
                Text("Ty").font(.headline).foregroundStyle(Theme.brand)
                Spacer()
                Text("STATISTIKY").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text(lastName(b.players[them].name)).font(.headline)
            }
            VStack(spacing: 12) {
                if b.setsToWin > 1 { statRow("Sety", "\(b.sets[me])", "\(b.sets[them])") }
                statRow("Legy", "\(b.legs[me])", "\(b.legs[them])")
                statRow("Průměr", b.average(me).map { String(format: "%.1f", $0) } ?? "–", b.average(them).map { String(format: "%.1f", $0) } ?? "–")
                statRow("Šipek", "\(b.dartsThrown[me])", "\(b.dartsThrown[them])")
                statRow("180", "\(b.s180[me])", "\(b.s180[them])")
                statRow("Nejvyšší zavření", b.high[me].map(String.init) ?? "–", b.high[them].map(String.init) ?? "–")
                if b.ownCheckoutVisits > 0 {
                    statRow("Tvoje zavření", "\(b.ownCheckouts)/\(b.ownCheckoutVisits)", "")
                }
            }
            .padding(16)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Spacer(minLength: 0)
        }
        .padding(20)
        .padding(.top, 8)
        .foregroundStyle(.white)
        .presentationDetents([.medium])
        .presentationBackground(MatchColors.background)
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }

    // MARK: Historie

    private struct LogVisit: Identifiable {
        let id: Int
        let legTitle: String
        let slot: Int
        let darts: String
        let result: String
        let remaining: Int
    }

    /// Kola zápasu přepočítaná z odehraných šipek, nejnovější nahoře.
    private var logVisits: [LogVisit] {
        guard let m = match else { return [] }
        var b = LiveBoard(match: m)
        var out: [LogVisit] = []
        for d in darts.prefix(shown) {
            let leg = b.setsToWin > 1 ? "Set \(b.setNo) · Leg \(b.legNo)" : "Leg \(b.legNo)"
            let event = b.apply(d)
            let labels = b.visit.map(label).joined(separator: "  ")
            switch event {
            case .dart: continue
            case .visit(let slot, let score):
                out.append(LogVisit(id: out.count, legTitle: leg, slot: slot, darts: labels, result: "\(score)", remaining: b.remaining[slot]))
            case .bust:
                out.append(LogVisit(id: out.count, legTitle: leg, slot: d.slot, darts: labels, result: "BUST", remaining: b.remaining[d.slot]))
            case .leg(let slot, let checkout):
                out.append(LogVisit(id: out.count, legTitle: leg, slot: slot, darts: labels, result: "Zavřeno \(checkout)", remaining: 0))
            }
        }
        return out.reversed()
    }

    private var logSheet: some View {
        NavigationStack {
            let visits = logVisits
            let legs = visits.reduce(into: [String]()) { if !$0.contains($1.legTitle) { $0.append($1.legTitle) } }
            List {
                if visits.isEmpty {
                    Text("Zatím nepadla žádná šipka.").foregroundStyle(.secondary)
                }
                ForEach(legs, id: \.self) { leg in
                    Section(leg) {
                        ForEach(visits.filter { $0.legTitle == leg }) { v in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(v.slot == board?.userSlot ? Theme.brand : .white.opacity(0.5))
                                    .frame(width: 8, height: 8)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(v.slot == board?.userSlot ? "Ty" : lastName(board?.players[v.slot].name ?? ""))
                                        .font(.subheadline.weight(.semibold))
                                    Text(v.darts).font(.caption).monospacedDigit().foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(v.result).font(.headline).monospacedDigit()
                                        .foregroundStyle(v.result == "BUST" ? MatchColors.coral : .white)
                                    Text("zbývá \(v.remaining)").font(.caption).monospacedDigit().foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Historie zápasu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { showLog = false } } }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Zavři to

    private func checkoutPanel(_ b: LiveBoard) -> some View {
        let remaining = b.remaining[b.userSlot]
        let thrown = b.visitSlot == b.userSlot ? b.visit.count : 0
        let closable = CheckoutRoute.route(remaining, darts: 3 - thrown) != nil
        return VStack(spacing: 10) {
            HStack {
                Text(closable ? "ZAVŘI \(remaining) NA 3 ŠIPKY" : "TOHLE SE UŽ NEZAVŘE")
                    .font(.system(size: 13, weight: .heavy))
                    .kerning(1.5)
                    .foregroundStyle(closable ? Theme.brand : .white.opacity(0.55))
                Spacer()
                // Kolik šipek z pokusu ještě zbývá
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .fill(i < 3 - thrown ? Theme.brand : .white.opacity(0.15))
                            .frame(width: 8, height: 8)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("Zbývá šipek: \(3 - thrown)")
            }
            .padding(.horizontal, 4)
            ManualScorePad(multiplier: $multiplier) { dart in
                Task { await throwDart(dart) }
            }
            .disabled(working)
            .opacity(working ? 0.5 : 1)
            Button {
                awaiting = false
                Task { await advance(skip: true) }
            } label: {
                Label("Přeskočit", systemImage: "forward.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Capsule())
            .disabled(working || thrown > 0)
            .opacity(working || thrown > 0 ? 0.4 : 1)
        }
    }

    // MARK: Výsledek

    private func resultPanel(_ b: LiveBoard) -> some View {
        let won = b.winner == b.userSlot
        let me = b.userSlot, them = 1 - b.userSlot
        return VStack(spacing: 18) {
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                Image(systemName: won ? "trophy.fill" : "xmark.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(won ? Theme.brand : .white.opacity(0.5))
                Text(won ? "Výhra" : "Prohra")
                    .font(.system(size: 44, weight: .black).width(.expanded))
                Text(verbatim: b.setsToWin > 1 ? "\(b.sets[me]) : \(b.sets[them]) v setech" : "\(b.legs[me]) : \(b.legs[them])")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.7))
            }
            VStack(spacing: 10) {
                statRow("Průměr", b.average(me).map { String(format: "%.1f", $0) } ?? "–", b.average(them).map { String(format: "%.1f", $0) } ?? "–")
                statRow("180", "\(b.s180[me])", "\(b.s180[them])")
                statRow("Nejvyšší zavření", b.high[me].map(String.init) ?? "–", b.high[them].map(String.init) ?? "–")
                if b.ownCheckoutVisits > 0 {
                    statRow("Tvoje zavření", "\(b.ownCheckouts)/\(b.ownCheckoutVisits)", "")
                }
            }
            .padding(16)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Spacer(minLength: 0)
            Button(action: onClose) {
                Label("Zpět do kariéry", systemImage: "arrow.uturn.backward")
                    .font(.headline)
                    .foregroundStyle(won ? .black : .white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(won ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.12)), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .sensoryFeedback(won ? .success : .error, trigger: finished)
    }

    private func statRow(_ title: String, _ mine: String, _ theirs: String) -> some View {
        HStack {
            Text(mine).font(.headline.weight(.bold)).monospacedDigit().foregroundStyle(Theme.brand)
                .frame(width: 80, alignment: .leading)
            Spacer()
            Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).kerning(1).foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text(theirs).font(.headline.weight(.bold)).monospacedDigit()
                .frame(width: 80, alignment: .trailing)
        }
    }

    // MARK: Průběh

    private func start() async {
        guard let api else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do {
            let m = try await api.match(careerID, match: matchID)
            match = m
            board = LiveBoard(match: m)
            darts = m.darts
            if m.finished {
                await pump(fast: true)
                finished = true
                return
            }
            await pump(fast: true)
            await advance()
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Další kus simulace ze serveru a jeho přehrání.
    private func advance(skip: Bool = false) async {
        guard let api, !working else { return }
        working = true
        do {
            let r = try await api.autoplay(careerID, match: matchID, interactive: true, skip: skip)
            match = r.match
            darts = r.match.darts
            await pump()
            working = false
            if r.finished || r.match.finished {
                withAnimation { finished = true }
            } else if r.awaitingCheckout {
                instant = false
                multiplier = 1
                withAnimation { awaiting = true }
            } else {
                await advance()
            }
        } catch {
            working = false
            self.error = error.localizedDescription
        }
    }

    /// Tvoje šipka na zavření.
    private func throwDart(_ dart: Dart) async {
        guard let api, let m = match, let userSlot = m.userSlot, !working else { return }
        working = true
        let thrown = CareerMatch.Thrown(seq: m.nextSeq, slot: userSlot, ai: false, leg: m.leg, segment: dart.segment, multiplier: dart.multiplier, score: dart.score)
        if shown == darts.count {
            darts.append(thrown)
            await pump()
        }
        do {
            let next = try await api.dart(careerID, match: matchID, seq: m.nextSeq, dartId: UUID(), segment: dart.segment, multiplier: dart.multiplier)
            match = next
            darts = next.darts
            working = false
            let stillMine = next.status == "in_progress" && next.activeSlot == userSlot && !next.visit.isEmpty
            if !stillMine {
                withAnimation { awaiting = false }
                await pump()
                if next.finished {
                    withAnimation { finished = true }
                } else {
                    await advance()
                }
            }
        } catch {
            working = false
            self.error = error.localizedDescription
        }
    }

    /// Přehraje šipky, které ještě nebyly vidět.
    private func pump(fast: Bool = false) async {
        while shown < darts.count {
            while paused && !fast && !instant { try? await Task.sleep(for: .milliseconds(150)) }
            let d = darts[shown]
            shown += 1
            guard var b = board else { return }
            let event = b.apply(d)
            let quick = fast || instant
            withAnimation(quick ? nil : .snappy(duration: 0.22)) { board = b }
            if quick { continue }
            pulse += 1
            try? await Task.sleep(for: .seconds(0.24 / speed))
            switch event {
            case .dart:
                // Nové kolo: poslední skóre zmizí, ať nepatří k šipkám, které se právě hází
                if b.visit.count == 1 { pop = nil }
            case .visit(let slot, let score):
                showPop(score == 180 ? "180" : "\(score)", big: score >= 100, color: score == 180 ? Theme.brand : (slot == b.userSlot ? Theme.brand : .white))
                try? await Task.sleep(for: .seconds(0.55 / speed))
            case .bust:
                showPop("BUST", big: false, color: MatchColors.coral)
                try? await Task.sleep(for: .seconds(0.55 / speed))
            case .leg(let slot, let checkout):
                pop = nil
                let mine = slot == b.userSlot
                banner = LiveBanner(title: mine ? "LEG PRO TEBE" : "LEG SOUPEŘE", detail: "Zavřeno \(checkout)", mine: mine)
                try? await Task.sleep(for: .seconds(1.5 / speed))
                banner = nil
            }
        }
    }

    private func showPop(_ text: String, big: Bool, color: Color) {
        pop = LivePop(text: text, big: big, color: color)
    }

    private func label(_ d: CareerMatch.Thrown) -> String {
        if d.score == 0 { return "–" }
        if d.segment == 25 { return d.multiplier == 2 ? "BULL" : "25" }
        return (d.multiplier == 3 ? "T" : d.multiplier == 2 ? "D" : "") + "\(d.segment)"
    }

    private func lastName(_ full: String) -> String {
        full.split(separator: " ").last.map(String.init) ?? full
    }
}

// MARK: - Model přenosu

private struct LivePop: Equatable {
    let id = UUID()
    var text: String
    var big: Bool
    var color: Color
}

private struct LiveBanner: Equatable {
    let id = UUID()
    var title: String
    var detail: String
    var mine: Bool
}

/// Stav přenosu přepočítaný ze šipek (501, double out), nezávisle na serveru, aby šel animovat po šipce.
struct LiveBoard {
    struct Player { var name: String; var photo: String? }
    enum Event { case dart, visit(Int, Int), bust, leg(Int, Int) }

    var players: [Player]
    var userSlot: Int
    var legsToWin: Int
    var setsToWin: Int
    var remaining = [501, 501]
    var legs = [0, 0]
    var sets = [0, 0]
    var points = [0, 0]
    var dartsThrown = [0, 0]
    var s180 = [0, 0]
    var high: [Int?] = [nil, nil]
    var visit: [CareerMatch.Thrown] = []
    var visitSlot: Int?
    var visitStart = 501
    var visitOpen = false
    var legStarter: Int?
    var lastSlot: Int?
    var legNo = 1
    var setNo = 1
    var winner: Int?
    /// Tvoje návštěvy v interaktivním režimu (hozené ručně) a kolik z nich skončilo zavřením.
    var ownCheckoutVisits = 0
    var ownCheckouts = 0

    init(match m: CareerMatch) {
        players = m.players.map { Player(name: $0.name, photo: $0.photo) }
        if players.count < 2 { players += Array(repeating: Player(name: "Soupeř", photo: nil), count: 2 - players.count) }
        userSlot = m.userSlot ?? 0
        legsToWin = max(1, m.legsToWin)
        setsToWin = max(1, m.setsToWin)
    }

    /// Kdo je na řadě: rozehraná návštěva, jinak soupeř posledního hráče.
    var toThrow: Int? {
        if visitOpen { return visitSlot }
        guard let lastSlot else { return legStarter }
        return 1 - lastSlot
    }

    func average(_ slot: Int) -> Double? {
        dartsThrown[slot] > 0 ? Double(points[slot]) / Double(dartsThrown[slot]) * 3 : nil
    }

    mutating func apply(_ d: CareerMatch.Thrown) -> Event {
        let slot = d.slot
        if !visitOpen || visitSlot != slot {
            visit = []
            visitSlot = slot
            visitStart = remaining[slot]
            visitOpen = true
            if legStarter == nil { legStarter = slot }
            if !d.ai && slot == userSlot { ownCheckoutVisits += 1 }
        }
        visit.append(d)
        dartsThrown[slot] += 1
        let after = remaining[slot] - d.score
        if after < 0 || after == 1 || (after == 0 && d.multiplier != 2) {
            points[slot] -= visitStart - remaining[slot]
            remaining[slot] = visitStart
            closeVisit(slot)
            return .bust
        }
        remaining[slot] = after
        points[slot] += d.score
        if after == 0 {
            let checkout = visitStart
            high[slot] = max(high[slot] ?? 0, checkout)
            if !d.ai && slot == userSlot { ownCheckouts += 1 }
            closeVisit(slot)
            legWon(slot)
            return .leg(slot, checkout)
        }
        if visit.count == 3 {
            let score = visitStart - after
            if score == 180 { s180[slot] += 1 }
            closeVisit(slot)
            return .visit(slot, score)
        }
        return .dart
    }

    private mutating func closeVisit(_ slot: Int) {
        visitOpen = false
        lastSlot = slot
    }

    private mutating func legWon(_ slot: Int) {
        legs[slot] += 1
        let starter = legStarter ?? slot
        legStarter = nil
        // Další leg začíná druhý hráč (server to tak střídá); než padne šipka, ukazuj ho jako na řadě
        lastSlot = starter
        if legs[slot] >= legsToWin {
            if setsToWin > 1 {
                sets[slot] += 1
                if sets[slot] >= setsToWin { winner = slot; return }
                legs = [0, 0]
                setNo += 1
                legNo = 0
            } else {
                winner = slot
                return
            }
        }
        // Konečné skóre zůstává na tabuli, nový leg se nachystá jen když se hraje dál
        legNo += 1
        remaining = [501, 501]
    }
}

/// Doporučená cesta k zavření (stejná logika jako nápověda serveru, jen pro zobrazení).
enum CheckoutRoute {
    static func route(_ remaining: Int, darts: Int) -> [String]? {
        guard remaining >= 2, remaining <= 170, darts >= 1 else { return nil }
        return search(remaining, darts)
    }

    /// Popisek z cesty (T20, D16, BULL, 25, 7) jako šipka pro sloty hodu.
    static func dart(_ label: String) -> Dart? {
        switch label {
        case "BULL": return Dart(25, 2)
        case "25": return Dart(25, 1)
        default:
            let m = label.hasPrefix("T") ? 3 : label.hasPrefix("D") ? 2 : 1
            return Int(m == 1 ? label : String(label.dropFirst())).map { Dart($0, m) }
        }
    }

    private static let doubles: [(String, Int)] = [("D20", 40), ("D16", 32), ("D18", 36), ("D12", 24), ("D10", 20), ("D8", 16), ("D19", 38), ("D17", 34), ("D15", 30), ("D14", 28), ("D13", 26), ("D11", 22), ("D9", 18), ("D6", 12), ("D4", 8), ("D5", 10), ("D7", 14), ("D3", 6), ("D2", 4), ("D1", 2), ("BULL", 50)]
    private static let setups: [(String, Int)] = {
        var out: [(String, Int)] = [("T20", 60), ("T19", 57), ("T18", 54), ("T17", 51), ("T16", 48), ("T15", 45), ("T14", 42), ("T13", 39), ("T12", 36), ("T11", 33), ("T10", 30), ("BULL", 50), ("25", 25)]
        out += (1...20).reversed().map { ("\($0)", $0) }
        return out
    }()

    private static func search(_ r: Int, _ darts: Int) -> [String]? {
        if let d = doubles.first(where: { $0.1 == r }) { return [d.0] }
        guard darts > 1 else { return nil }
        for s in setups where r - s.1 >= 2 {
            if let rest = search(r - s.1, darts - 1) { return [s.0] + rest }
        }
        return nil
    }
}

fileprivate extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

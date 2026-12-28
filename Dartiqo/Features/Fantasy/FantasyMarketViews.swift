import SwiftUI

// MARK: - Kolo

/// Kolo: všechna kola s mými body, výsledek vybraného kola a celá sestava s body po hráčích.
struct FantasyGameweekTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var selectedID: Int?
    @State private var failed = false
    /// Po prvním otevření se body natočí, kruh dokreslí a sloupce dorostou.
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var detail: FantasyResults.LineupPlayer?
    @State private var share: FantasyShareRef?
    @State private var scrolled = false
    @State private var matchesOf: FantasyGameweek?
    /// Okraj, od kterého začíná výběr kola: na iPadu stejný jako u obsahu uprostřed, posouvá se ale přes celé okno.
    @State private var margin: CGFloat = 16

    private var current: FantasyGameweek? { store.gameweeks.first { $0.id == selectedID } ?? store.latestRound }
    private var results: FantasyResults? { current.flatMap { store.rounds[$0.id] } }

    /// Zástupce, dokud nedorazí seznam kol: obrazovka má od začátku konečné rozložení.
    private static let pending = FantasyGameweek(id: -1, sequence: 1, name: "Kolo 1", status: "COMPLETED", competition: "MAIN", startsAt: nil, endsAt: nil, deadlineAt: nil, month: nil,
                                                 scoringProfile: "BASIC", tournamentMultiplier: 1, dataVerification: "VERIFIED", tournaments: [])

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let gw = current ?? (store.gameweeksLoaded ? nil : Self.pending) {
                    picker.frame(maxWidth: WideLayout.usesColumns ? .infinity : WideLayout.readable)
                    VStack(alignment: .leading, spacing: 16) { round(gw) }
                        .frame(maxWidth: WideLayout.readable)
                } else {
                    FantasyPlaceholder(symbol: "calendar", title: "Zatím žádná kola", text: "Kola vznikají z ověřeného kalendáře PDC.")
                        .padding(.top, 30)
                        .frame(maxWidth: WideLayout.readable)
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity)
        }
        .onGeometryChange(for: CGFloat.self) { WideLayout.usesColumns ? max(0, ($0.size.width - WideLayout.readable) / 2) + 16 : 16 } action: { margin = $0 }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 130 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? scrolledTitle : seasonTitle)
        .toolbar {
            // Místo v liště drží už podle historie, ať při načtení neposkočí zvonek
            if let gw = current, canShare(gw) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { share = FantasyShareRef(kind: .result, gameweekID: gw.id) } label: {
                        Label("Sdílet výsledek", systemImage: "square.and.arrow.up")
                    }
                    .disabled(results == nil)
                    .tint(FantasyStyle.bar)
                }
            }
        }
        .task(id: current?.id) { await load() }
        .task {
            guard !revealed else { return }
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.7)) { revealed = true }
        }
        .islandRefresh(fill: false) {
            async let history: Void = store.loadRoundHistory()
            await load(force: true)
            await history
        }
        .navigationDestination(item: $matchesOf) { FantasyMatchesScreen(gameweek: $0).tint(Theme.brand) }
        .steadySheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .steadySheet(item: $detail) { p in
            pointsSheet(p)
                .presentationDetents([.medium, .large])
        }
    }

    /// Výsledek kola, sestava a co se v kole dělo.
    @ViewBuilder private func round(_ gw: FantasyGameweek) -> some View {
        let r = results
        score(r?.gameweek ?? gw, r)
        if r == nil && failed {
            retry
        } else {
            lineup(r?.gameweek ?? gw, r)
        }
        if ["IN_PROGRESS", "VERIFYING", "COMPLETED"].contains(gw.status), gw.id > 0 { matchesLink(gw) }
        if let r {
            Group {
                FantasyMissionsSection(gameweekID: r.gameweek.id)
                top(r)
            }
            .transition(.opacity)
        }
    }

    /// Kola se číslují v každé sezóně od jedničky, proto je nahoře vždy vidět, které sezóny jsou.
    private var seasonTitle: String { store.dashboard?.season.map { "Sezóna \($0.code)" } ?? "" }

    /// Po odscrollování zůstane v liště číslo kola i s body (celý název turnaje by se do ní nevešel).
    private var scrolledTitle: String {
        guard let r = results else { return "Kolo" }
        return ["Kolo \(r.gameweek.sequence)", r.myLineup?.totalPoints.map { "\(FantasyText.points($0)) b." }].compactMap { $0 }.joined(separator: " · ")
    }

    /// Název turnaje kola. Kolo pojmenované „Kolo N · doplněk“ ukáže doplněk, číslo je u něj vždy zvlášť.
    private static func title(_ gw: FantasyGameweek) -> String {
        let parts = gw.name.components(separatedBy: " · ")
        guard parts[0] == "Kolo \(gw.sequence)" else { return gw.name }
        return parts.count > 1 ? parts.dropFirst().joined(separator: " · ") : gw.tournaments?.first?.name ?? gw.name
    }

    private func canShare(_ gw: FantasyGameweek) -> Bool {
        guard let r = store.rounds[gw.id] else { return store.roundHistory[gw.id] != nil }
        return r.myLineup.map { $0.valid && $0.totalPoints != nil } ?? false
    }

    private func matchesLink(_ gw: FantasyGameweek) -> some View {
        Button { matchesOf = gw } label: {
            HStack(spacing: 14) {
                Image(systemName: "list.bullet.rectangle.portrait").font(.title3.weight(.semibold)).foregroundStyle(store.clubColor).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Všechny zápasy").font(.body.weight(.bold))
                    Text("Výsledky a statistiky od prvního kola").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(.white)
            .padding(16)
            .contentShape(Rectangle())
            .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(FantasyPressStyle())
        .padding(.horizontal, 16)
    }

    private var retry: some View {
        VStack(spacing: 12) {
            Text("Kolo se nepodařilo načíst.").foregroundStyle(.secondary)
            Button("Zkusit znovu") { Task { await load(force: true) } }.buttonStyle(.glass)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: Výběr kola

    /// Moje body v kole: z načtených výsledků, jinak z historie.
    private func points(_ gw: FantasyGameweek) -> Double? {
        store.rounds[gw.id]?.myLineup?.totalPoints ?? store.roundHistory[gw.id]?.points
    }

    /// Kola jako karty s celým názvem a mými body (nejnovější vlevo).
    private var picker: some View {
        let best = max(store.gameweeks.compactMap { points($0) }.max() ?? 1, 1)
        return ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    if store.gameweeks.isEmpty {
                        ForEach(-6 ..< 0, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.07)).frame(width: 148, height: 84)
                        }
                    }
                    ForEach(store.gameweeks) { gw in round(gw, best: best).id(gw.id) }
                }
                .padding(.horizontal, margin)
            }
            .scrollIndicators(.hidden)
            .onChange(of: current?.id, initial: true) { old, id in
                guard let id else { return }
                withAnimation(old == id ? nil : .snappy) { proxy.scrollTo(id, anchor: .center) }
            }
        }
        .padding(.top, 2)
    }

    private func round(_ gw: FantasyGameweek, best: Double) -> some View {
        let on = current?.id == gw.id
        let pts = points(gw)
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button { withAnimation(.snappy) { selectedID = gw.id } } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("Kolo \(gw.sequence)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.65)) : AnyShapeStyle(.secondary))
                    Spacer(minLength: 0)
                    if let pts {
                        Text(FantasyText.points(pts))
                            .font(.system(size: 14, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    } else {
                        Image(systemName: Self.statusSymbol(gw.status))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.6)) : AnyShapeStyle(.secondary))
                    }
                }
                .lineLimit(1)
                Text(Self.title(gw))
                    .font(.footnote.weight(.bold))
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.8)
                    .multilineTextAlignment(.leading)
                // Délka pruhu ukazuje, jak se kolo povedlo proti mému nejlepšímu
                Capsule()
                    .fill(on ? Color.black.opacity(0.18) : Color.white.opacity(0.08))
                    .frame(height: 4)
                    .overlay(alignment: .leading) {
                        GeometryReader { g in
                            Capsule().fill(on ? Color.black : store.clubColor).frame(width: g.size.width * max(pts ?? 0, 0) / best)
                        }
                    }
                    .opacity(pts == nil ? 0 : 1)
            }
            .foregroundStyle(on ? .black : .white)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: 148)
            .background(on ? store.clubColor : Color.white.opacity(0.07), in: shape)
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityLabel("Kolo \(gw.sequence), \(Self.title(gw)), \(pts.map { "\(FantasyText.points($0)) bodů" } ?? FantasyText.gameweekStatus(gw.status))")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private static func statusSymbol(_ status: String) -> String {
        switch status {
        case "OPEN": "pencil"
        case "LOCKED": "lock.fill"
        case "IN_PROGRESS", "VERIFYING": "hourglass"
        case "COMPLETED": "minus"
        case "CANCELLED", "POSTPONED", "SUSPENDED": "xmark"
        default: "calendar"
        }
    }

    // MARK: Výsledek kola

    /// Název a stav kola, moje body velkým písmem, pořadí a kruh „top X %“; penalizace, karta a odměna jen když jsou.
    /// Dokud výsledek nedorazí, vezme body, pořadí, kartu a odměnu z historie.
    private func score(_ gw: FantasyGameweek, _ r: FantasyResults?) -> some View {
        let l = r?.myLineup
        let h = r == nil ? store.roundHistory[gw.id] : nil
        let pending = r == nil && h == nil && ["IN_PROGRESS", "VERIFYING", "COMPLETED"].contains(gw.status)
        let known = l?.totalPoints ?? h?.points
        let shown: Double? = known ?? (pending ? 88 : nil)
        let rank = l?.rank ?? h?.rank
        // Server posílá percentil jako „top X %“ (pořadí / počet × 100)
        let topPercent: Double? = h?.percentile ?? l.flatMap { l in
            if let p = l.percentile { return p }
            guard let rank = l.rank, l.participants > 0 else { return nil }
            return Double(rank) / Double(l.participants) * 100
        }
        let status = [FantasyText.gameweekStatus(gw.status), known == nil ? nil : (l?.pointsStatus ?? h?.status) == "FINAL" ? "finální body" : "průběžné body"]
        let more = extras(gw, l, h)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("KOLO \(gw.sequence)").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(store.clubColor).fantasyPending(gw.id < 0)
                    Text(Self.title(gw)).font(FantasyStyle.display(22)).kerning(-0.6).lineLimit(nil).fixedSize(horizontal: false, vertical: true).fantasyPending(gw.id < 0)
                    Text(status.compactMap { $0 }.joined(separator: " · "))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .fantasyPending(gw.id < 0)
                    if let first = gw.tournaments?.first, first.name != Self.title(gw) {
                        let others = (gw.tournaments?.count ?? 1) - 1
                        Text(others > 0 ? "\(first.name) +\(others)" : first.name).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let shown {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(FantasyText.points(revealed || pending ? shown : 0))
                                .font(FantasyStyle.display(60))
                                .kerning(-2.5)
                                .foregroundStyle(store.clubColor)
                                .contentTransition(.numericText())
                            Text("b.").font(.title3.weight(.heavy)).foregroundStyle(.secondary)
                        }
                        .minimumScaleFactor(0.5)
                        .fantasyPending(pending)
                        Text(rank.map { "\($0). místo" + (l.map { " z \($0.participants.formatted())" } ?? "") } ?? "Pořadí zatím není")
                            .font(.subheadline.weight(.bold))
                            .contentTransition(.numericText())
                            .fantasyPending(pending)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 8)
                if pending {
                    Circle().stroke(Color.white.opacity(0.1), lineWidth: 8).frame(width: 84, height: 84)
                } else if known != nil, let topPercent {
                    percentileRing(topPercent)
                }
            }
            if let l, !l.valid {
                Label(l.invalidReason ?? "Sestava nebyla platná.", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            if !more.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(more, id: \.label) { metric($0.value, $0.label, tint: $0.tint) }
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }

    private func extras(_ gw: FantasyGameweek, _ l: FantasyResults.Lineup?, _ h: FantasyHistoryRow?) -> [(value: String, label: String, tint: Color)] {
        var out: [(value: String, label: String, tint: Color)] = []
        if let l, l.transferPenalty > 0 { out.append(("−\(FantasyText.points(l.transferPenalty)) b.", "Za přestupy", .red)) }
        if let c = l?.chip ?? h?.chip { out.append((store.chips.first { $0.code == c }?.name ?? c, "Taktická karta", .white)) }
        if let reward = l?.reward?.amount ?? h?.reward { out.append((reward.display, "Odměna", Theme.positive)) }
        if gw.tournamentMultiplier != 1 { out.append(("×\(FantasyText.points(gw.tournamentMultiplier))", "Major", .white)) }
        return out
    }

    /// Kruh „top X %“: vyplněná část je podíl hráčů, kteří skončili za mnou.
    private func percentileRing(_ topPercent: Double) -> some View {
        let top = max(1, Int(topPercent.rounded(.up)))
        let share = 1 - min(100, max(0, topPercent)) / 100
        return ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
            Circle()
                .trim(from: 0, to: revealed ? max(0.02, min(1, share)) : 0)
                .stroke(store.clubColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: store.clubColor.opacity(0.6), radius: 6)
            VStack(spacing: -2) {
                Text("TOP").font(.system(size: 9, weight: .heavy)).kerning(1).foregroundStyle(.secondary)
                Text("\(top) %").font(.system(size: 17, weight: .heavy).width(.expanded)).minimumScaleFactor(0.6)
            }
        }
        .frame(width: 84, height: 84)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mezi nejlepšími \(top) procenty")
    }

    private func metric(_ value: String, _ label: String, tint: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ title: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.bold))
            Spacer()
            if let trailing { Text(trailing).font(.footnote).foregroundStyle(.secondary) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    // MARK: Sestava

    /// Řádek sestavy: hráč, jeho body a proč jich má tolik.
    private struct Line: Identifiable {
        var slot: String
        var name: String?
        var photo: FantasyPhoto?
        var points: Double?
        var note: String
        var captain = false
        var vice = false
        var role = false
        var muted = false
        var pending = false
        var player: FantasyResults.LineupPlayer?
        var id: String { slot }
    }

    /// Celá pětice pod sebou s body. Dokud kolo nezačne, ukazuje se sestava, která je na něj připravená.
    /// Při načítání drží místo stejných pět řádků, takže se jen doplní jména a dorostou sloupce.
    @ViewBuilder private func lineup(_ gw: FantasyGameweek, _ r: FantasyResults?) -> some View {
        let upcoming = gw.id == store.team?.gameweek?.id
        let l = r?.myLineup
        if l != nil || (r == nil && !upcoming) {
            let lines = l.map { l in l.players.map { line($0, l) } }
                ?? store.slots.map { Line(slot: $0, name: "Jméno hráče", note: "", pending: true) }
            lineupCard(lines, title: "Moje sestava", hint: "Klepni na hráče pro rozpad", lineup: l)
        } else if upcoming, store.lineup.contains(where: { $0.playerId != nil }) {
            lineupCard(store.lineup.map { s in
                Line(slot: s.slot, name: s.name, photo: s.photo, note: s.incoming ? "neuložený" : "",
                     captain: s.playerId != nil && s.playerId == store.effectiveCaptain, vice: s.playerId != nil && s.playerId == store.effectiveVice)
            }, title: "Moje sestava", hint: "Body naskočí po začátku kola")
        } else {
            Label(upcoming ? "Na tohle kolo ještě nemáš vybranou sestavu." : "V tomto kole nemáš uzamčenou sestavu.", systemImage: "moon.zzz")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
        }
    }

    private func line(_ p: FantasyResults.LineupPlayer, _ l: FantasyResults.Lineup) -> Line {
        // Na pozici (Tactical Five) je kapitán jen jednou z pozic, páska by se opakovala
        let captain = p.position == nil && p.playerId == l.effectiveCaptainPlayerId
        let idle = p.breakdown?.benched != nil ? "nenastoupil, vyčerpaná rotace" : p.played == false ? "v kole nehrál" : nil
        var notes: [String] = []
        if let idle {
            notes.append(idle)
        } else {
            if let f = p.breakdown?.captainFactor, f != 1 { notes.append("kapitán ×\(FantasyText.points(f))") }
            if let b = p.breakdown?.roleBonus, b != 0 { notes.append("role +\(FantasyText.points(b))") }
            if p.position != nil, let b = p.breakdown {
                if b.fallback == true { notes.append("bez podrobných statistik") }
                else if let x = b.specialization, x != 0 { notes.append("pozice \(Self.signed(x))") }
            }
        }
        if p.isTemporary { notes.append("dočasný") }
        return Line(slot: p.slot, name: p.name, photo: p.photo, points: p.points, note: notes.joined(separator: " · "), captain: captain,
                    vice: p.isViceCaptain && !captain, role: p.role != nil, muted: idle != nil, player: p)
    }

    private static func signed(_ v: Double) -> String { (v < 0 ? "−" : "+") + FantasyText.points(abs(v)) }

    /// Kolik zápasů kola už má hráč za sebou.
    private static func played(_ p: FantasyResults.LineupPlayer) -> String? {
        guard let m = p.matches, !m.isEmpty else { return nil }
        let done = m.filter { $0.status == "FINISHED" }.count
        return done == m.count ? "\(done) záp." : "\(done) z \(m.count) záp."
    }

    private func lineupCard(_ lines: [Line], title: String, hint: String, lineup l: FantasyResults.Lineup? = nil) -> some View {
        let best = max(lines.compactMap(\.points).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.title3.weight(.bold))
                Spacer()
                Text(hint).font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 20)
            VStack(spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.element.id) { i, line in
                    Button { detail = line.player } label: { lineupRow(line, best: best, index: i) }
                        .buttonStyle(FantasyPressStyle())
                        .disabled(line.player == nil)
                }
                if let sum = l.flatMap({ Self.sumText($0) }) {
                    Divider().overlay(Color.white.opacity(0.12)).padding(.horizontal, 14)
                    Text(sum)
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                if let at = FantasyText.date(l?.updatedAt) {
                    Text("Přepočítáno \(at.formatted(.dateTime.day().month().hour().minute()))")
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 14).padding(.top, 4).padding(.bottom, 8)
                }
            }
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
        }
        .foregroundStyle(.white)
    }

    /// Z čeho se skládají body kola; jen když se liší od součtu bodů hráčů (přestupy, mise a úpravy).
    private static func sumText(_ l: FantasyResults.Lineup) -> String? {
        guard let players = l.playersPoints, let total = l.totalPoints, abs(total - players) >= 0.005 else { return nil }
        var text = "hráči \(FantasyText.points(players))"
        if l.transferPenalty > 0 { text += " − přestupy \(FantasyText.points(l.transferPenalty))" }
        let rest = total - players + l.transferPenalty
        if abs(rest) >= 0.005 { text += " \(rest < 0 ? "−" : "+") mise a úpravy \(FantasyText.points(abs(rest)))" }
        return text + " = \(FantasyText.points(total)) b."
    }

    private func lineupRow(_ line: Line, best: Double, index: Int) -> some View {
        let color = FantasyStyle.categoryColor(line.slot)
        return HStack(spacing: 12) {
            FantasyFace(name: line.pending ? "" : line.name, photo: line.photo, color: color, size: 48)
                .opacity(line.pending ? 0.3 : 1)
                .overlay(alignment: .topTrailing) {
                    Group {
                        if line.captain { FantasyArmband(letter: "C") } else if line.vice { FantasyArmband(letter: "V", filled: false).background(.black, in: Circle()) }
                    }
                    .offset(x: 7, y: -5)
                }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(line.name ?? "Volné místo").font(.body.weight(.bold)).foregroundStyle(line.name == nil ? .secondary : .primary).fantasyPending(line.pending)
                    if line.role { Image(systemName: "bolt.fill").font(.caption2).foregroundStyle(Theme.brand) }
                }
                HStack(spacing: 5) {
                    if FantasyPosition(rawValue: line.slot) != nil { FantasyPositionIcon(code: line.slot, size: 11).foregroundStyle(color) }
                    Text(FantasySlot.name(line.slot)).foregroundStyle(color)
                    if let m = line.player.flatMap({ Self.played($0) }), !line.muted { Text(m).foregroundStyle(.secondary) }
                    if !line.note.isEmpty { Text(line.note).foregroundStyle(line.muted ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)) }
                }
                .font(.footnote.weight(.semibold))
                if line.points != nil || line.pending {
                    let share = revealed ? min(1, max(0, (line.points ?? 0) / best)) : 0
                    GeometryReader { g in
                        Capsule().fill(Color.white.opacity(0.08))
                            .overlay(alignment: .leading) { Capsule().fill(color).frame(width: g.size.width * share) }
                            .animation(reduceMotion ? nil : .smooth(duration: 0.6).delay(Double(index) * 0.06), value: share)
                    }
                    .frame(height: 4)
                    .padding(.top, 2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            Text(line.points.map { FantasyText.points($0) } ?? (line.pending ? "00,0" : "—"))
                .font(.system(size: 22, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(line.points == nil ? .secondary : .primary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .fantasyPending(line.pending)
                .frame(width: 84, alignment: .trailing)
        }
        .opacity(line.muted ? 0.6 : 1)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([FantasySlot.name(line.slot), line.name ?? "volné místo", line.captain && !line.note.contains("kapitán") ? "kapitán" : nil, line.vice ? "vicekapitán" : nil,
                             line.note.isEmpty ? nil : line.note, line.points.map { "\(FantasyText.points($0)) bodů" }].compactMap { $0 }.joined(separator: ", "))
    }

    private func pointsSheet(_ p: FantasyResults.LineupPlayer) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    FantasyFace(name: p.name, photo: p.photo, color: FantasyStyle.categoryColor(p.slot), size: 62)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: p.position ?? p.category, showMultiplier: p.position == nil)
                        Text(p.name).font(FantasyStyle.display(20)).kerning(-0.6).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(FantasyText.points(p.points)).font(FantasyStyle.display(34)).foregroundStyle(Theme.brand)
                        Text("bodů").font(.system(size: 12, weight: .bold)).foregroundStyle(FantasyStyle.dim)
                    }
                }
                if p.breakdown?.benched != nil {
                    Label("Nenastoupil – vyčerpaná rotace", systemImage: "arrow.triangle.2.circlepath").font(.system(size: 14, weight: .semibold)).foregroundStyle(.orange)
                } else if p.played == false {
                    Label("V kole nehrál", systemImage: "moon.zzz.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(FantasyStyle.dim)
                }
                if p.isTemporary { Label("Dočasný hráč (Money Boost)", systemImage: "bolt.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.brand) }
                if let b = p.breakdown {
                    breakdown(b)
                        .padding(16)
                        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    Text("Rozpad bodů zatím není – čeká se na výsledky.").font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                }
                if let m = p.matches, !m.isEmpty { matches(m) }
                FantasyPhotoCredit(photo: p.photo)
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    /// Zápasy hráče v kole s body na jeho pozici a stavem ověření.
    private func matches(_ rows: [FantasyResults.Match]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Zápasy v kole").font(.headline)
            ForEach(rows) { m in
                HStack(spacing: 12) {
                    Image(systemName: m.won == nil ? (m.status == "IN_PROGRESS" ? "dot.radiowaves.left.and.right" : "clock") : m.won == true ? "checkmark" : "xmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(m.won == true ? .black : .white)
                        .frame(width: 24, height: 24)
                        .background(m.won == true ? Theme.positive : Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text([m.opponent ?? "Soupeř neznámý", m.score?.replacingOccurrences(of: ":", with: " : ")].compactMap { $0 }.joined(separator: "  ")).font(.subheadline.weight(.bold))
                        Text("\(FantasyRound.name(m.round)), \(matchStatus(m))").font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    Text(m.points.map { "\(FantasyText.points($0)) b." } ?? "—").font(.subheadline.weight(.heavy)).monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func matchStatus(_ m: FantasyResults.Match) -> String {
        if m.status == "IN_PROGRESS" { return "hraje se" }
        if m.status != "FINISHED" { return FantasyText.date(m.scheduledAt).map { "začíná \($0.formatted(.dateTime.weekday(.abbreviated).hour().minute()))" } ?? "čeká na začátek" }
        if m.resultType == "WALKOVER" || m.resultType == "BYE" { return "postup bez hry" }
        return m.verification == "VERIFIED" ? "ověřeno" : "výsledek se ověřuje"
    }

    private func breakdown(_ b: FantasyBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach((b.events ?? [:]).sorted { $0.key < $1.key }, id: \.key) { k, v in
                line(FantasyText.event(k), FantasyText.points(v))
            }
            Divider().overlay(FantasyStyle.line)
            line("Základ", FantasyText.points(b.base))
            if let code = b.position, let p = b.positionPoints {
                line("Body na pozici \(FantasySlot.name(code))", FantasyText.points(p))
                if let x = b.specialization, x != 0 { line("z toho díky pozici", Self.signed(x)) }
                if b.fallback == true {
                    Text("U některého zápasu chybí podrobné statistiky, pozice tam boduje podle výhry a legů.").font(.footnote).foregroundStyle(FantasyStyle.dim)
                }
            }
            if let r = b.roleBonus, r != 0 { line("Taktická role", "+" + FantasyText.points(r)) }
            if let m = b.categoryMultiplier { line("Kategorie", "×" + FantasyText.points(m)) }
            if let c = b.captainFactor, c != 1 { line("Kapitán", "×" + FantasyText.points(c)) }
            if let x = b.chipExtra, x != 0 { line("Karta", "+" + FantasyText.points(x)) }
            if let t = b.tournamentMultiplier, t != 1 { line("Major", "×" + FantasyText.points(t)) }
        }
        .font(.system(size: 13))
        .padding(.top, 4)
    }

    private func line(_ a: String, _ b: String) -> some View {
        HStack {
            Text(a).foregroundStyle(FantasyStyle.dim)
            Spacer()
            Text(b).foregroundStyle(.white).fontWeight(.bold)
        }
    }

    /// Nejlepší hráči kola: medaile pro první tři, sloupec bodů vůči nejlepšímu a značka hráčů z mé sestavy.
    @ViewBuilder
    private func top(_ r: FantasyResults) -> some View {
        if !r.topPlayers.isEmpty {
            let players = Array(r.topPlayers.prefix(10))
            let best = max(players.map(\.points).max() ?? 1, 1)
            let mine = Set(r.myLineup?.players.map(\.playerId) ?? [])
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("Nejlepší hráči kola")
                VStack(spacing: 0) {
                    ForEach(Array(players.enumerated()), id: \.element.id) { i, p in
                        HStack(spacing: 12) {
                            FantasyRankBadge(rank: i + 1)
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 6) {
                                    Text(p.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                    if mine.contains(p.playerId) {
                                        Text("MŮJ")
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundStyle(.black)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(store.clubColor, in: Capsule())
                                    }
                                    if p.dataStatus != "VERIFIED" {
                                        Image(systemName: "clock").font(.caption2).foregroundStyle(.orange)
                                    }
                                }
                                GeometryReader { g in
                                    Capsule().fill(Color.white.opacity(0.08))
                                        .overlay(alignment: .leading) {
                                            Capsule()
                                                .fill(i == 0 ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(Color.white.opacity(0.35)))
                                                .frame(width: g.size.width * max(0.04, p.points / best))
                                        }
                                }
                                .frame(height: 4)
                            }
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(FantasyText.points(p.points)).font(.body.weight(.heavy)).monospacedDigit()
                                Text("\(p.matchesPlayed) záp.").font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(minWidth: 52, alignment: .trailing)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .accessibilityElement(children: .combine)
                        if i < players.count - 1 {
                            Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 58)
                        }
                    }
                }
                .padding(.vertical, 4)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 16)
            }
        }
    }

    private func load(force: Bool = false) async {
        guard let id = current?.id else { return }
        failed = false
        let ok = await store.loadRound(id, force: force)
        if !Task.isCancelled && current?.id == id { failed = !ok }
    }
}

/// Ikona a text těsně u sebe (řádky trhu).
struct FantasyCompactLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

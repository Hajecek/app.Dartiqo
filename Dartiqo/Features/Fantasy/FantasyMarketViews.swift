import SwiftUI

// MARK: - Kolo

/// Kolo: všechna kola s mými body, výsledek vybraného kola a celá sestava s body po hráčích.
struct FantasyGameweekTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var selectedID: Int?
    /// Načtená kola, ať je přepínání mezi nimi okamžité.
    @State private var loaded: [Int: FantasyResults] = [:]
    @State private var history: [Int: FantasyHistoryRow] = [:]
    @State private var failed = false
    @State private var detail: FantasyResults.LineupPlayer?
    @State private var share: FantasyShareRef?
    @State private var scrolled = false

    private var results: FantasyResults? { selectedID.flatMap { loaded[$0] } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                picker
                if let r = results {
                    score(r)
                    lineup(r)
                    FantasyMissionsSection(gameweekID: r.gameweek.id)
                    top(r)
                } else if store.gameweeks.isEmpty {
                    FantasyPlaceholder(symbol: "calendar", title: "Zatím žádná kola", text: "Kola vznikají z ověřeného kalendáře PDC.").padding(.top, 30)
                } else if failed {
                    VStack(spacing: 12) {
                        Text("Kolo se nepodařilo načíst.").foregroundStyle(.secondary)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                } else {
                    VStack(spacing: 12) { FantasySkeleton(height: 150); FantasySkeleton(height: 300) }.padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 130 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? scrolledTitle : "")
        .toolbar {
            if let r = results, let l = r.myLineup, l.valid, l.totalPoints != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { share = FantasyShareRef(kind: .result, gameweekID: r.gameweek.id) } label: {
                        Label("Sdílet výsledek", systemImage: "square.and.arrow.up")
                    }
                    .tint(FantasyStyle.bar)
                }
            }
        }
        .task(id: selectedID) { await load() }
        .task {
            guard let rows = try? await store.backend?.history() else { return }
            withAnimation(.snappy) { history = Dictionary(rows.map { ($0.gameweekId, $0) }, uniquingKeysWith: { a, _ in a }) }
        }
        .onChange(of: store.gameweeks.map(\.id), initial: true) {
            if selectedID == nil {
                selectedID = store.gameweeks.first(where: { ["IN_PROGRESS", "VERIFYING", "COMPLETED", "LOCKED"].contains($0.status) })?.id ?? store.gameweeks.first?.id
            }
        }
        .islandRefresh(fill: false) { await load() }
        .sheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .sheet(item: $detail) { p in
            pointsSheet(p)
                .presentationDetents([.medium, .large])
        }
    }

    /// Po odscrollování zůstane v liště název kola i s body.
    private var scrolledTitle: String {
        guard let r = results else { return "Kolo" }
        return [Self.shortName(r.gameweek), r.myLineup?.totalPoints.map { "\(FantasyText.points($0)) b." }].compactMap { $0 }.joined(separator: " · ")
    }

    /// Jen „Kolo N“, doplněk názvu za tečkou se vynechává.
    private static func shortName(_ gw: FantasyGameweek) -> String {
        gw.name.components(separatedBy: " · ").first ?? gw.name
    }

    // MARK: Výběr kola

    /// Moje body v kole: z načtených výsledků, jinak z historie.
    private func points(_ gw: FantasyGameweek) -> Double? {
        loaded[gw.id]?.myLineup?.totalPoints ?? history[gw.id]?.points
    }

    /// Kola jako sloupce s mými body (nejnovější vlevo); výška sloupce ukazuje, jak se kolo povedlo proti ostatním.
    private var picker: some View {
        let best = max(store.gameweeks.compactMap { points($0) }.max() ?? 1, 1)
        return ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(store.gameweeks) { gw in round(gw, best: best).id(gw.id) }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selectedID, initial: true) { old, id in
                guard let id else { return }
                withAnimation(old == id ? nil : .snappy) { proxy.scrollTo(id, anchor: .center) }
            }
        }
        .padding(.top, 2)
    }

    private func round(_ gw: FantasyGameweek, best: Double) -> some View {
        let on = selectedID == gw.id
        let pts = points(gw)
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button { withAnimation(.snappy) { selectedID = gw.id } } label: {
            VStack(spacing: 5) {
                VStack {
                    Spacer(minLength: 0)
                    if let pts {
                        Capsule()
                            .fill(on ? Color.black : store.clubColor)
                            .frame(width: 8, height: max(6, 26 * max(pts, 0) / best))
                    } else {
                        Image(systemName: Self.statusSymbol(gw.status))
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.6)) : AnyShapeStyle(.secondary))
                    }
                }
                .frame(height: 26)
                Text(pts.map { FantasyText.points($0) } ?? "—")
                    .font(.system(size: 16, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("Kolo \(gw.sequence)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.65)) : AnyShapeStyle(.secondary))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(on ? .black : .white)
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .frame(width: 68)
            .background(on ? store.clubColor : Color.white.opacity(0.07), in: shape)
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityLabel("\(gw.name), \(pts.map { "\(FantasyText.points($0)) bodů" } ?? FantasyText.gameweekStatus(gw.status))")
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
    private func score(_ r: FantasyResults) -> some View {
        let l = r.myLineup
        let gw = r.gameweek
        // Server posílá percentil jako „top X %“ (pořadí / počet × 100)
        let topPercent: Double? = l.flatMap { l in
            if let p = l.percentile { return p }
            guard let rank = l.rank, l.participants > 0 else { return nil }
            return Double(rank) / Double(l.participants) * 100
        }
        let status = [FantasyText.gameweekStatus(gw.status), l?.totalPoints == nil ? nil : l?.pointsStatus == "FINAL" ? "finální body" : "průběžné body"]
        let more = extras(r)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Self.shortName(gw)).font(FantasyStyle.display(22)).kerning(-0.6)
                    Text(status.compactMap { $0 }.joined(separator: " · "))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if let first = gw.tournaments?.first {
                        let others = (gw.tournaments?.count ?? 1) - 1
                        Text(others > 0 ? "\(first.name) +\(others)" : first.name).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let total = l?.totalPoints {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(FantasyText.points(total))
                                .font(FantasyStyle.display(60))
                                .kerning(-2.5)
                                .foregroundStyle(store.clubColor)
                                .contentTransition(.numericText())
                            Text("b.").font(.title3.weight(.heavy)).foregroundStyle(.secondary)
                        }
                        .minimumScaleFactor(0.5)
                        Text(l?.rank.map { "\($0). místo z \((l?.participants ?? 0).formatted())" } ?? "Pořadí zatím není")
                            .font(.subheadline.weight(.bold))
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 8)
                if l?.totalPoints != nil, let topPercent { percentileRing(topPercent) }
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

    private func extras(_ r: FantasyResults) -> [(value: String, label: String, tint: Color)] {
        var out: [(value: String, label: String, tint: Color)] = []
        if let l = r.myLineup {
            if l.transferPenalty > 0 { out.append(("−\(FantasyText.points(l.transferPenalty)) b.", "Za přestupy", .red)) }
            if let c = l.chip { out.append((store.chips.first { $0.code == c }?.name ?? c, "Taktická karta", .white)) }
            if let reward = l.reward { out.append((reward.amount.display, "Odměna", Theme.positive)) }
        }
        if r.gameweek.tournamentMultiplier != 1 { out.append(("×\(FantasyText.points(r.gameweek.tournamentMultiplier))", "Major", .white)) }
        return out
    }

    /// Kruh „top X %“: vyplněná část je podíl hráčů, kteří skončili za mnou.
    private func percentileRing(_ topPercent: Double) -> some View {
        let top = max(1, Int(topPercent.rounded(.up)))
        let share = 1 - min(100, max(0, topPercent)) / 100
        return ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
            Circle()
                .trim(from: 0, to: max(0.02, min(1, share)))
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
        var player: FantasyResults.LineupPlayer?
        var id: String { slot }
    }

    /// Celá pětice pod sebou s body. Dokud kolo nezačne, ukazuje se sestava, která je na něj připravená.
    @ViewBuilder private func lineup(_ r: FantasyResults) -> some View {
        let upcoming = r.gameweek.id == store.team?.gameweek?.id
        if let l = r.myLineup {
            lineupCard(l.players.map { line($0, l) }, title: "Moje sestava", hint: "Klepni na hráče pro rozpad", lineup: l)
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
        let captain = p.playerId == l.effectiveCaptainPlayerId
        let idle = p.breakdown?.benched != nil ? "nenastoupil, vyčerpaná rotace" : p.played == false ? "v kole nehrál" : nil
        var notes: [String] = []
        if let idle {
            notes.append(idle)
        } else {
            if let f = p.breakdown?.captainFactor, f != 1 { notes.append("kapitán ×\(FantasyText.points(f))") }
            if let b = p.breakdown?.roleBonus, b != 0 { notes.append("role +\(FantasyText.points(b))") }
        }
        if p.isTemporary { notes.append("dočasný") }
        return Line(slot: p.slot, name: p.name, photo: p.photo, points: p.points, note: notes.joined(separator: " · "), captain: captain,
                    vice: p.isViceCaptain && !captain, role: p.role != nil, muted: idle != nil, player: p)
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
                ForEach(lines) { line in
                    Button { detail = line.player } label: { lineupRow(line, best: best) }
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

    private func lineupRow(_ line: Line, best: Double) -> some View {
        let color = FantasyStyle.categoryColor(line.slot)
        let cat = FantasyCategory(rawValue: line.slot)
        return HStack(spacing: 12) {
            FantasyFace(name: line.name, photo: line.photo, color: color, size: 48)
                .overlay(alignment: .topTrailing) {
                    Group {
                        if line.captain { FantasyArmband(letter: "C") } else if line.vice { FantasyArmband(letter: "V", filled: false).background(.black, in: Circle()) }
                    }
                    .offset(x: 7, y: -5)
                }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(line.name ?? "Volné místo").font(.body.weight(.bold)).foregroundStyle(line.name == nil ? .secondary : .primary)
                    if line.role { Image(systemName: "bolt.fill").font(.caption2).foregroundStyle(Theme.brand) }
                }
                HStack(spacing: 5) {
                    Text(cat?.name ?? line.slot).foregroundStyle(color)
                    if !line.note.isEmpty { Text(line.note).foregroundStyle(line.muted ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)) }
                }
                .font(.footnote.weight(.semibold))
                if let pts = line.points {
                    GeometryReader { g in
                        Capsule().fill(Color.white.opacity(0.08))
                            .overlay(alignment: .leading) { Capsule().fill(color).frame(width: g.size.width * min(1, max(0, pts / best))) }
                    }
                    .frame(height: 4)
                    .padding(.top, 2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            Text(line.points.map { FantasyText.points($0) } ?? "—")
                .font(.system(size: 22, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(line.points == nil ? .secondary : .primary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 84, alignment: .trailing)
        }
        .opacity(line.muted ? 0.6 : 1)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([cat?.name ?? line.slot, line.name ?? "volné místo", line.captain && !line.note.contains("kapitán") ? "kapitán" : nil, line.vice ? "vicekapitán" : nil,
                             line.note.isEmpty ? nil : line.note, line.points.map { "\(FantasyText.points($0)) bodů" }].compactMap { $0 }.joined(separator: ", "))
    }

    private func pointsSheet(_ p: FantasyResults.LineupPlayer) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    FantasyFace(name: p.name, photo: p.photo, color: FantasyStyle.categoryColor(p.slot), size: 62)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: p.category, showMultiplier: true)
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
                FantasyPhotoCredit(photo: p.photo)
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    private func breakdown(_ b: FantasyBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach((b.events ?? [:]).sorted { $0.key < $1.key }, id: \.key) { k, v in
                line(FantasyText.event(k), FantasyText.points(v))
            }
            Divider().overlay(FantasyStyle.line)
            line("Základ", FantasyText.points(b.base))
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

    private func load() async {
        guard let id = selectedID, let backend = store.backend else { return }
        failed = false
        do {
            let r = try await backend.results(id)
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { loaded[id] = r }
        } catch {
            if !Task.isCancelled && selectedID == id { failed = loaded[id] == nil }
        }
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

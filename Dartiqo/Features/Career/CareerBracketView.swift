import SwiftUI

/// Interaktivní vyřazovací pavouk turnaje. Nahoře kola, swipem do stran se posouváš po kolech
/// a pavouk se stáhne tak, aby vybrané kolo mělo zápasy pod sebou a další kolo vedle něj.
struct CareerBracketView: View {
    let tournamentID: Int
    @EnvironmentObject private var store: CareerStore
    @State private var detail: CareerTournamentDetail?
    @State private var error: String?

    init(tournamentID: Int, detail: CareerTournamentDetail? = nil) {
        self.tournamentID = tournamentID
        _detail = State(initialValue: detail)
    }

    var body: some View {
        Group {
            if let detail, let bracket = CareerBracket(detail) {
                CareerBracketCanvas(bracket: bracket, title: detail.tournament.name)
            } else if let error {
                ContentUnavailableView("Pavouka se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
            } else if detail != nil {
                ContentUnavailableView("Pavouk zatím není", systemImage: "list.bullet.indent", description: Text("Los vyřazovací části ještě neproběhl."))
            } else {
                ProgressView().tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .task(id: store.revision) { await load() }
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            detail = try await api.tournament(store.careerID, tournament: tournamentID)
            error = nil
        } catch {
            if detail == nil { self.error = error.localizedDescription }
        }
    }
}

// MARK: Data

/// Vyřazovací kola seřazená od prvního. Zápas `i` v kole `j` posílá vítěze do zápasu `i / 2` v kole `j + 1`.
struct CareerBracket {
    struct Column: Identifiable {
        let round: CareerTournamentDetail.Round
        /// Zápasy podle slotu; `nil` = zápas ještě není nalosovaný.
        let matches: [CareerTournamentDetail.Match?]
        var id: Int { round.id }
    }

    let columns: [Column]

    init?(_ d: CareerTournamentDetail) {
        let rounds = d.rounds
            .filter { $0.stage == nil || $0.stage == "knockout" || $0.stage == "playoff" }
            .sorted { $0.no < $1.no }
        guard let first = rounds.first, !first.matches.isEmpty else { return nil }
        var count = first.matches.count
        var columns: [Column] = []
        for round in rounds {
            let n = max(count, round.matches.count)
            columns.append(Column(round: round, matches: (0..<n).map { round.matches[safe: $0] }))
            count = max(1, n / 2)
        }
        self.columns = columns
    }

    /// Kolo s tvým posledním zápasem, jinak poslední rozehrané.
    var startColumn: Int {
        if let i = columns.lastIndex(where: { $0.matches.contains { $0?.isUser == true } }) { return i }
        if let i = columns.lastIndex(where: { $0.round.status != "scheduled" }) { return i }
        return 0
    }
}

// MARK: Pavouk

private enum BracketMetrics {
    static let cardHeight: CGFloat = 98
    static let gap: CGFloat = 12
    static var unit: CGFloat { cardHeight + gap }
    static let columnGap: CGFloat = 26
    static let leading: CGFloat = 16

    static func columnWidth(_ width: CGFloat) -> CGFloat { min(300, width * 0.66) }

    /// Výška slotu sloupce: vybrané kolo má zápasy těsně pod sebou, každé další kolo dvojnásobek.
    static func slot(column: Int, focus: Double) -> CGFloat {
        unit * pow(2, max(0, CGFloat(column) - focus))
    }

    static func center(column: Int, index: Int, focus: Double) -> CGFloat {
        slot(column: column, focus: focus) * (CGFloat(index) + 0.5)
    }

    static func x(column: Int, focus: Double, width: CGFloat) -> CGFloat {
        leading + (CGFloat(column) - focus) * (columnWidth(width) + columnGap)
    }
}

private struct CareerBracketCanvas: View {
    let bracket: CareerBracket
    let title: String
    @State private var focus: Double = 0
    @State private var dragStart: Double?
    @State private var selected: CareerTournamentDetail.Match?
    @State private var openPlayer: Int?
    @State private var didSetFocus = false
    @State private var scroll = ScrollPosition(edge: .top)
    @State private var scrollY: CGFloat = 0

    private var current: Int { Int(focus.rounded()).clamped(0, bracket.columns.count - 1) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            VStack(spacing: 0) {
                header
                roundBar
                ScrollView(.vertical) {
                    canvas(width: width)
                        .padding(.top, 8)
                        .padding(.bottom, 60)
                }
                .scrollIndicators(.hidden)
                .scrollPosition($scroll)
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in scrollY = y }
                .simultaneousGesture(drag(width: width))
            }
        }
        .onAppear {
            guard !didSetFocus else { return }
            didSetFocus = true
            let start = bracket.startColumn
            focus = Double(start)
            // Tvůj zápas rovnou na obrazovce, s kouskem předchozího nad ním
            if let mine = bracket.columns[start].matches.firstIndex(where: { $0?.isUser == true }), mine > 0 {
                scroll.scrollTo(y: max(0, CGFloat(mine) * BracketMetrics.unit - BracketMetrics.unit * 0.6))
            }
        }
        .steadySheet(item: $selected) { match in
            CareerBracketMatchSheet(match: match, round: round(of: match)) { id in
                selected = nil
                openPlayer = id
            }
            .presentationDetents([.height(300)])
            .presentationDragIndicator(.visible)
        }
        .navigationDestination(item: $openPlayer) { id in CareerPlayerView(playerID: id) }
        .sensoryFeedback(.selection, trigger: current)
    }

    // MARK: Hlavička a kola

    private var header: some View {
        let round = bracket.columns[current].round
        return VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 30, weight: .black).width(.expanded))
                .kerning(-0.8)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: "\(round.name) · \(CareerText.date(round.date, year: false)) · " + (round.setsToWin > 1 ? "na \(round.setsToWin) sety" : "na \(round.legsToWin) legy"))
                .font(.system(size: 12, weight: .semibold))
                .kerning(1)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.42))
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    private var roundBar: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(bracket.columns.enumerated()), id: \.element.id) { index, column in
                        let on = index == current
                        let mine = column.matches.contains { $0?.isUser == true }
                        Button { move(to: index, from: Double(current)) } label: {
                            HStack(spacing: 6) {
                                if index == bracket.columns.count - 1 {
                                    Image(systemName: "trophy.fill").font(.system(size: 11, weight: .bold))
                                }
                                Text(column.round.name)
                                if mine && !on {
                                    Circle().fill(Theme.brand).frame(width: 6, height: 6)
                                }
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(on ? Theme.onAccent : .white.opacity(0.7))
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .background(on ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color(white: 0.11)), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .id(index)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .padding(.vertical, 14)
            .onChange(of: current) { _, value in
                withAnimation(.snappy) { proxy.scrollTo(value, anchor: .center) }
            }
            .onAppear { proxy.scrollTo(current, anchor: .center) }
        }
    }

    // MARK: Plátno

    private func canvas(width: CGFloat) -> some View {
        let count = bracket.columns[current].matches.count
        let height = CGFloat(max(1, count)) * BracketMetrics.unit
        return ZStack(alignment: .topLeading) {
            BracketConnectors(bracket: bracket, focus: focus, width: width)
                .stroke(Color.white.opacity(0.16), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            ForEach(Array(bracket.columns.enumerated()), id: \.element.id) { column, col in
                ForEach(Array(col.matches.enumerated()), id: \.offset) { index, match in
                    BracketCard(match: match, number: index + 1, live: match?.status == "in_progress")
                        .frame(width: BracketMetrics.columnWidth(width), height: BracketMetrics.cardHeight)
                        .modifier(BracketPlacement(focus: focus, column: column, index: index, width: width))
                        .onTapGesture { if let match, match.p1 != nil || match.p2 != nil { selected = match } }
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .clipped()
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: count)
    }

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) || dragStart != nil else { return }
                if dragStart == nil { dragStart = focus }
                let step = BracketMetrics.columnWidth(width) + BracketMetrics.columnGap
                let raw = (dragStart ?? focus) - value.translation.width / step
                focus = raw.clamped(-0.25, Double(bracket.columns.count - 1) + 0.25)
            }
            .onEnded { value in
                guard let start = dragStart else { return }
                dragStart = nil
                let step = BracketMetrics.columnWidth(width) + BracketMetrics.columnGap
                let projected = start - value.predictedEndTranslation.width / step
                let target = (projected.rounded()).clamped(max(0, start.rounded() - 1), min(Double(bracket.columns.count - 1), start.rounded() + 1))
                move(to: Int(target), from: start.rounded())
            }
    }

    /// Přepne kolo a posune svislý scroll tak, aby zůstaly vidět stejné zápasy a jejich pokračování.
    private func move(to target: Int, from start: Double) {
        let ratio = pow(2, CGFloat(start) - CGFloat(target))
        let y = max(0, scrollY * ratio)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            focus = Double(target)
            scroll.scrollTo(y: y)
        }
    }

    private func round(of match: CareerTournamentDetail.Match) -> CareerTournamentDetail.Round? {
        bracket.columns.first { $0.matches.contains { $0?.id == match.id } }?.round
    }
}

/// Umístění karty podle plynulého `focus`, aby karty i čáry jely při animaci spolu.
private struct BracketPlacement: ViewModifier, Animatable {
    var focus: Double
    let column: Int
    let index: Int
    let width: CGFloat

    var animatableData: Double {
        get { focus }
        set { focus = newValue }
    }

    func body(content: Content) -> some View {
        let distance = Double(column) - focus
        content
            .offset(x: BracketMetrics.x(column: column, focus: focus, width: width),
                    y: BracketMetrics.center(column: column, index: index, focus: focus) - BracketMetrics.cardHeight / 2)
            .opacity(distance < -0.5 ? max(0, 1 + (distance + 0.5) * 2) : 1)
    }
}

/// Spojnice dvou zápasů s tím, do kterého jde vítěz.
private struct BracketConnectors: Shape {
    let bracket: CareerBracket
    var focus: Double
    let width: CGFloat

    var animatableData: Double {
        get { focus }
        set { focus = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = BracketMetrics.columnWidth(width)
        for column in bracket.columns.indices.dropLast() where Double(column) >= focus - 1 {
            let next = bracket.columns[column + 1].matches.count
            let x0 = BracketMetrics.x(column: column, focus: focus, width: width) + w
            let x1 = BracketMetrics.x(column: column + 1, focus: focus, width: width)
            let mid = x0 + (x1 - x0) / 2
            for i in 0..<next {
                let target = BracketMetrics.center(column: column + 1, index: i, focus: focus)
                for source in [2 * i, 2 * i + 1] where source < bracket.columns[column].matches.count {
                    let y = BracketMetrics.center(column: column, index: source, focus: focus)
                    path.move(to: CGPoint(x: x0, y: y))
                    path.addLine(to: CGPoint(x: mid - 8, y: y))
                    path.addQuadCurve(to: CGPoint(x: mid, y: y + (target > y ? 8 : -8)), control: CGPoint(x: mid, y: y))
                    path.addLine(to: CGPoint(x: mid, y: target))
                }
                path.move(to: CGPoint(x: mid, y: target))
                path.addLine(to: CGPoint(x: x1, y: target))
            }
        }
        return path
    }
}

// MARK: Karta zápasu

private struct BracketCard: View {
    let match: CareerTournamentDetail.Match?
    let number: Int
    let live: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(verbatim: "#\(number)")
                    .monospacedDigit()
                if match?.isUser == true {
                    Text("TY")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 6)
                        .frame(height: 16)
                        .background(Theme.brand, in: Capsule())
                }
                Spacer(minLength: 4)
                if live {
                    HStack(spacing: 4) {
                        Circle().fill(Theme.positive).frame(width: 6, height: 6)
                        Text("ŽIVĚ")
                    }
                    .foregroundStyle(Theme.positive)
                } else if match?.status == "bye" {
                    Text("VOLNÝ LOS")
                } else if match?.status == "walkover" {
                    Text("SKREČ")
                }
            }
            .font(.system(size: 11, weight: .semibold))
            .kerning(0.6)
            .foregroundStyle(.white.opacity(0.38))
            .frame(height: 16)
            .padding(.bottom, 4)

            line(match?.p1, slot: 0)
            line(match?.p2, slot: 1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(white: match?.isUser == true ? 0.12 : 0.085), in: shape)
        .overlay(shape.strokeBorder(match?.isUser == true ? Theme.brand.opacity(0.9) : Color.white.opacity(0.06), lineWidth: match?.isUser == true ? 1.5 : 1))
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }

    private func line(_ p: CareerPlayerRef?, slot: Int) -> some View {
        let played = match?.isPlayed ?? false
        let won = p != nil && p?.id == match?.winnerId && played
        let lost = played && !won
        return HStack(spacing: 8) {
            if let p {
                p.avatar(size: 22)
            } else {
                Circle().fill(Color.white.opacity(0.07)).frame(width: 22, height: 22)
            }
            Text(p.map { $0.isMe ? "Ty" : $0.name } ?? (match?.status == "bye" ? "—" : "Čeká se"))
                .font(.system(size: 15, weight: won ? .bold : .medium))
                .foregroundStyle(p == nil ? .white.opacity(0.3) : (lost ? .white.opacity(0.45) : .white))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 6)
            if played, match?.status != "walkover", let avg = match?.averages[safe: slot] ?? nil {
                Text(String(format: "%.1f", avg))
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.35))
            }
            if played || live {
                Text(match?.status == "walkover" ? (won ? "W" : "–") : "\(match?.score[safe: slot] ?? 0)")
                    .font(.system(size: 18, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(won ? Theme.brand : .white.opacity(lost ? 0.4 : 0.85))
                    .frame(minWidth: 16, alignment: .trailing)
            }
        }
        .frame(height: 30)
    }
}

// MARK: Detail zápasu

private struct CareerBracketMatchSheet: View {
    let match: CareerTournamentDetail.Match
    let round: CareerTournamentDetail.Round?
    var openPlayer: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let round {
                Text(verbatim: "\(round.name) · \(CareerText.date(round.date, year: false))")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.45))
            }
            HStack(alignment: .center, spacing: 12) {
                side(match.p1, slot: 0)
                VStack(spacing: 4) {
                    if match.isPlayed && match.status != "walkover" {
                        Text(verbatim: "\(match.score[safe: 0] ?? 0) : \(match.score[safe: 1] ?? 0)")
                            .font(.system(size: 36, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text(match.sets ? "sety" : "legy")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    } else {
                        Text(match.status == "in_progress" ? "Hraje se" : (match.status == "walkover" ? "Skreč" : "vs"))
                            .font(.system(size: 18, weight: .heavy).width(.expanded))
                            .foregroundStyle(match.status == "in_progress" ? Theme.positive : .white.opacity(0.6))
                    }
                }
                .frame(minWidth: 96)
                side(match.p2, slot: 1)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(white: 0.06).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
    }

    private func side(_ p: CareerPlayerRef?, slot: Int) -> some View {
        let won = p != nil && p?.id == match.winnerId
        return Button {
            if let p { openPlayer(p.id) }
        } label: {
            VStack(spacing: 8) {
                if let p {
                    p.avatar(size: 64)
                        .overlay(alignment: .bottomTrailing) {
                            if won {
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Theme.onAccent)
                                    .padding(5)
                                    .background(Theme.brand, in: Circle())
                                    .offset(x: 4, y: 4)
                            }
                        }
                } else {
                    Circle().fill(Color.white.opacity(0.08)).frame(width: 64, height: 64)
                }
                Text(p.map { "\(CareerText.flag($0.country)) \($0.isMe ? "Ty" : $0.name)" } ?? "Čeká se")
                    .font(.system(size: 15, weight: won ? .bold : .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                if match.isPlayed, let avg = match.averages[safe: slot] ?? nil {
                    Text("průměr \(String(format: "%.1f", avg))")
                        .font(.system(size: 12))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(p == nil)
        .accessibilityHint(p == nil ? "" : "Otevře profil hráče")
    }
}

private extension Comparable {
    func clamped(_ low: Self, _ high: Self) -> Self { min(max(self, low), high) }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

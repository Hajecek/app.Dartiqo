import SwiftUI

/// Cesta rankedem v infu: kolik bodů chce každá úroveň a kolik ti chybí do kterékoli ligy.
/// Sloupce jsou hranice všech úrovní od Bronzu III po Mistra I, tahem prstem se vybírá liga.
struct RankedLadder: View {
    var standing: RankedStanding
    /// Body za výhru ve vlastní lize, z nich se počítá odhad výher.
    var winPoints: Int

    @State private var selected: RankedLeague

    private static let chartHeight: CGFloat = 104
    /// Počet úrovní pod Legendou.
    private static let steps = (RankedLeague.allCases.count - 1) * RankedRank.divisions

    init(standing: RankedStanding, winPoints: Int) {
        self.standing = standing
        self.winPoints = winPoints
        _selected = State(initialValue: standing.league)
    }

    // MARK: Výpočty

    private static func threshold(_ step: Int) -> Int { 100 + 40 * step + 10 * step * step }

    private static func position(_ step: Int) -> (league: RankedLeague, division: Int?) {
        guard step < steps else { return (.legend, nil) }
        let league = RankedLeague(tier: step / RankedRank.divisions)
        return (league, RankedRank.divisions - step % RankedRank.divisions)
    }

    private var currentStep: Int {
        standing.league.isTop ? Self.steps : RankedRank.step(standing.league, standing.division)
    }

    /// Body v aktuální úrovni, oříznuté na její hranici.
    private var points: Int {
        guard currentStep < Self.steps else { return standing.points }
        return min(max(standing.points, 0), Self.threshold(currentStep))
    }

    /// Kolik bodů chybí, než se dostaneš na úroveň `step`. Nil, když na ní nebo nad ní už jsi.
    private func missing(to step: Int) -> Int? {
        guard step > currentStep else { return nil }
        var total = Self.threshold(currentStep) - points
        for between in (currentStep + 1)..<step { total += Self.threshold(between) }
        return total
    }

    private func wins(for points: Int) -> Int {
        Int((Double(points) / Double(max(winPoints, 1))).rounded(.up))
    }

    private var journeyTotal: Int { (0..<Self.steps).reduce(0) { $0 + Self.threshold($1) } }
    private var journeyDone: Int {
        guard currentStep < Self.steps else { return journeyTotal }
        return (0..<currentStep).reduce(0) { $0 + Self.threshold($1) } + points
    }

    private func number(_ value: Int) -> String {
        value.formatted(.number.locale(Locale(identifier: "cs_CZ")))
    }

    private func winsWord(_ count: Int) -> String {
        switch count {
        case 1: "výhra"
        case 2...4: "výhry"
        default: "výher"
        }
    }

    // MARK: Vzhled

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            journey
            chart
            detail
        }
        .padding(18)
        .modifier(LobbyPanel())
        .sensoryFeedback(.selection, trigger: selected)
    }

    /// Kolik zbývá do Legendy a lišta celé cesty po ligách.
    private var journey: some View {
        let toLegend = missing(to: Self.steps)
        let share = Double(journeyDone) / Double(max(journeyTotal, 1))
        return VStack(alignment: .leading, spacing: 10) {
            if let toLegend {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Do Legendy ti chybí")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(number(toLegend))
                            .font(.system(size: 30, weight: .black).width(.expanded))
                            .foregroundStyle(.white)
                        Text("bodů")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    Text("To je asi \(number(wins(for: toLegend))) \(winsWord(wins(for: toLegend))) po \(winPoints) bodech, bez jediné prohry.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Jsi v Legendě. Body už jen rozhodují o pořadí.")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(RankedLeague.legend.style.light)
            }
            journeyBar(share: share)
            Text("Máš za sebou \(Int((share * 100).rounded(.down))) % cesty, \(number(journeyDone)) z \(number(journeyTotal)) bodů.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.4))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    /// Lišta celé cesty. Každá liga má úsek podle toho, kolik bodů chce.
    private func journeyBar(share: Double) -> some View {
        let leagues = RankedLeague.allCases.filter { !$0.isTop }
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                HStack(spacing: 2) {
                    ForEach(leagues) { league in
                        let total = league.thresholds.reduce(0, +)
                        Rectangle()
                            .fill(league.style.mid.opacity(0.28))
                            .frame(width: max(2, (width - 2 * CGFloat(leagues.count - 1)) * CGFloat(total) / CGFloat(journeyTotal)))
                    }
                }
                Rectangle()
                    .fill(LinearGradient(colors: [RankedLeague.bronze.style.mid, standing.league.style.light], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, width * share))
            }
            .clipShape(Capsule())
        }
        .frame(height: 10)
    }

    /// Sloupce hranic všech úrovní. Tah prstem nebo klepnutí vybere ligu.
    private var chart: some View {
        let maxThreshold = Double(Self.threshold(Self.steps - 1))
        return VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(RankedLeague.allCases) { league in
                    group(league, maxThreshold: maxThreshold)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: Self.chartHeight + 18, alignment: .bottom)
            HStack(spacing: 6) {
                ForEach(RankedLeague.allCases) { league in
                    RankedBadge(league: league, size: 20)
                        .frame(width: 24, height: 26)
                        .opacity(league == selected ? 1 : 0.4)
                        .scaleEffect(league == selected ? 1.15 : 1)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .contentShape(Rectangle())
        .overlay {
            GeometryReader { proxy in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let count = RankedLeague.allCases.count
                                let index = Int((value.location.x / max(proxy.size.width, 1)) * CGFloat(count))
                                let league = RankedLeague(tier: min(max(index, 0), count - 1))
                                if league != selected {
                                    withAnimation(.spring(duration: 0.3, bounce: 0.25)) { selected = league }
                                }
                            }
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hranice lig, vybraná \(selected.name)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if let up = selected.next { selected = up }
            case .decrement: if let down = selected.previous { selected = down }
            @unknown default: break
            }
        }
    }

    /// Tři sloupce jedné ligy, u Legendy otevřený sloupec bez stropu.
    @ViewBuilder
    private func group(_ league: RankedLeague, maxThreshold: Double) -> some View {
        let isSelected = league == selected
        let style = league.style
        if league.isTop {
            VStack(spacing: 4) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(style.light)
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(LinearGradient(colors: [style.mid.opacity(0), style.mid.opacity(isSelected ? 0.9 : 0.35)], startPoint: .top, endPoint: .bottom))
                    .frame(height: Self.chartHeight - 6)
                    .overlay(alignment: .bottom) { if currentStep == Self.steps { marker } }
            }
            .padding(.horizontal, 3)
            .background(selectionBackground(isSelected, style))
        } else {
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(stride(from: RankedRank.divisions, through: 1, by: -1)), id: \.self) { division in
                    bar(league: league, division: division, maxThreshold: maxThreshold, highlighted: isSelected)
                }
            }
            .padding(.horizontal, 3)
            .padding(.top, 18)
            .background(selectionBackground(isSelected, style))
        }
    }

    private func selectionBackground(_ selected: Bool, _ style: RankedLeagueStyle) -> some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(style.mid.opacity(selected ? 0.16 : 0))
            .padding(.vertical, -4)
    }

    private func bar(league: RankedLeague, division: Int, maxThreshold: Double, highlighted: Bool) -> some View {
        let step = RankedRank.step(league, division)
        let limit = Self.threshold(step)
        let height = max(4, Self.chartHeight * Double(limit) / maxThreshold)
        let style = league.style
        let filled: Double = step < currentStep ? 1 : step == currentStep ? Double(points) / Double(limit) : 0
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(style.mid.opacity(highlighted ? 0.45 : 0.2))
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(step == currentStep ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(style.light.opacity(highlighted ? 1 : 0.55)))
                .frame(height: height * filled)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            if step == currentStep { marker.offset(y: -16) }
        }
    }

    /// Žlutá značka „TY“ nad aktuální úrovní.
    private var marker: some View {
        Text("TY")
            .font(.system(size: 8, weight: .black))
            .foregroundStyle(.black)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(Theme.brand, in: Capsule())
            .fixedSize()
    }

    // MARK: Detail ligy

    private var detail: some View {
        let style = selected.style
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                RankedBadge(league: selected, size: 34)
                    .frame(width: 40, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(selected.name)
                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                        .foregroundStyle(style.light)
                    Text(selected.isTop ? "Bez úrovní a bez stropu" : "Celá liga \(number(selected.thresholds.reduce(0, +))) bodů")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                }
                Spacer(minLength: 0)
            }
            .id(selected)
            .transition(.opacity)
            VStack(spacing: 0) {
                if selected.isTop {
                    row(step: Self.steps)
                } else {
                    ForEach(Array(stride(from: RankedRank.divisions, through: 1, by: -1)), id: \.self) { division in
                        if division < RankedRank.divisions { OnlineRowDivider(leading: 46) }
                        row(step: RankedRank.step(selected, division))
                    }
                }
            }
            .padding(.horizontal, 12)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    /// Řádek úrovně: hranice a stav. Hotovo, tady jsi, nebo kolik chybí a kolik výher to je.
    private func row(step: Int) -> some View {
        let place = Self.position(step)
        let isTop = step >= Self.steps
        return HStack(spacing: 12) {
            RankedBadge(league: place.league, division: place.division, size: 26)
                .frame(width: 32, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(RankedRank.title(place.league, place.division))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Text(isTop ? "Body bez stropu" : "Postup na \(number(Self.threshold(step))) bodech")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .layoutPriority(1)
            Spacer(minLength: 8)
            status(step: step)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func status(step: Int) -> some View {
        if step < currentStep {
            Label("Hotovo", systemImage: "checkmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.positive)
        } else if step == currentStep {
            VStack(alignment: .trailing, spacing: 4) {
                OnlinePill(text: "TADY JSI")
                if step < Self.steps {
                    Text("\(number(points)) / \(number(Self.threshold(step)))")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                        .monospacedDigit()
                }
            }
        } else if let need = missing(to: step) {
            VStack(alignment: .trailing, spacing: 1) {
                Text("chybí \(number(need))")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                Text("≈ \(number(wins(for: need))) \(winsWord(wins(for: need)))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .contentTransition(.numericText())
        }
    }
}

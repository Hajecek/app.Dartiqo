import SwiftUI

/// Posun herního času: kalendář, ve kterém dny animovaně ubíhají až k další události
/// (třeba ke dni tvého zápasu). Klepnutím na den v kalendáři posuneš čas přesně tam.
struct CareerTimeTravelView: View {
    /// Čas se zastavil na rozhodnutí: zavřít kalendář a ukázat ho na přehledu.
    var onDecision: () -> Void
    @EnvironmentObject private var store: CareerStore
    @Environment(\.dismiss) private var dismiss

    /// Den, který kalendář ukazuje jako dnešek. Při posunu ubíhá den po dni.
    @State private var shown: Date?
    /// První den zobrazeného měsíce.
    @State private var month: Date?
    /// Den vybraný klepnutím, kam se má čas posunout.
    @State private var target: Date?
    @State private var running = false
    @State private var markers: [String: Marker] = [:]
    @State private var tick = 0
    @State private var arrived = 0
    @State private var travelled = 0
    /// Probíhající nebo právě doběhnutý posun: místo kalendáře se ukáže trhací kalendář.
    @State private var trip: Trip?
    @State private var landed = false

    private struct Marker: Equatable {
        var color: Color
        var title: String
        var isMatch: Bool
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if let trip {
                        CareerTravelStage(trip: trip, day: shown ?? trip.from, travelled: travelled, landed: landed)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        if landed {
                            status
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                            Button {
                                withAnimation(.snappy) { self.trip = nil; landed = false }
                            } label: {
                                Label("Zpět do kalendáře", systemImage: "calendar")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity)
                        }
                    } else {
                        header
                        calendar
                        status
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Herní čas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Zavřít")
                        .disabled(running)
                }
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(running)
        .sensoryFeedback(.selection, trigger: tick)
        .sensoryFeedback(.success, trigger: arrived)
        .onAppear(perform: sync)
        .onChange(of: store.state?.career.currentGameDate) { _, _ in
            if !running { sync() }
        }
    }

    // MARK: Hlavička

    private var header: some View {
        VStack(spacing: 4) {
            Text(shown.map { Self.long.string(from: $0) } ?? " ")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText(countsDown: false))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: 6) {
                if let season = store.state?.career.currentSeason {
                    Text("Sezóna \(String(season))")
                }
                if running || travelled > 0 {
                    Text("·")
                    Text(running ? "Ubíhá čas…" : "+\(travelled) \(Self.dayWord(travelled))")
                        .foregroundStyle(Theme.brand)
                        .contentTransition(.numericText())
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: Kalendář

    private var calendar: some View {
        VStack(spacing: 12) {
            HStack {
                Button { flip(-1) } label: {
                    Image(systemName: "chevron.left").frame(width: 36, height: 36)
                }
                .accessibilityLabel("Předchozí měsíc")
                Spacer()
                Text(month.map { Self.monthTitle.string(from: $0).capitalized(with: Self.cs) } ?? "")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .contentTransition(.interpolate)
                Spacer()
                Button { flip(1) } label: {
                    Image(systemName: "chevron.right").frame(width: 36, height: 36)
                }
                .accessibilityLabel("Další měsíc")
            }
            .font(.subheadline.weight(.bold))
            .disabled(running)

            HStack(spacing: 0) {
                ForEach(["Po", "Út", "St", "Čt", "Pá", "So", "Ne"], id: \.self) { d in
                    Text(d)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.35))
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
            .id(month)
            .transition(.opacity)

            legend
        }
        .padding(14)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.06))
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let key = Self.key(day)
        let isToday = shown.map { Self.cal.isDate($0, inSameDayAs: day) } ?? false
        let isPast = shown.map { day < $0 && !isToday } ?? false
        let isTarget = target.map { Self.cal.isDate($0, inSameDayAs: day) } ?? false
        let marker = markers[key]
        let selectable = canPick(day)

        return Button {
            guard selectable else { return }
            withAnimation(.snappy) { target = isTarget ? nil : day }
        } label: {
            VStack(spacing: 3) {
                Text("\(Self.cal.component(.day, from: day))")
                    .font(.system(size: 16, weight: isToday ? .heavy : .semibold, design: .rounded))
                    .foregroundStyle(isToday ? Theme.onAccent : .white.opacity(isPast ? 0.22 : 0.88))
                Group {
                    if let marker {
                        Image(systemName: marker.isMatch ? "target" : "circle.fill")
                            .font(.system(size: marker.isMatch ? 8 : 5, weight: .black))
                            .foregroundStyle(isToday ? Theme.onAccent : marker.color.opacity(isPast ? 0.35 : 1))
                    } else {
                        Color.clear
                    }
                }
                .frame(height: 8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background {
                if isToday {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.brand)
                        .shadow(color: Theme.brand.opacity(0.45), radius: 10)
                        .matchedGeometryEffect(id: "today", in: ns)
                } else if let marker, !isPast {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(marker.color.opacity(0.14))
                }
            }
            .overlay {
                if isTarget {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.brand, lineWidth: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(selectable)
        .accessibilityLabel(Self.long.string(from: day) + (marker.map { ", " + $0.title } ?? ""))
    }

    @Namespace private var ns

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(Image(systemName: "target"), Theme.brand, "Tvůj zápas")
            legendItem(Image(systemName: "circle.fill"), .orange, "Turnaj")
            Spacer()
            if store.isIdle && !running {
                Text("Klepni na den")
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.white.opacity(0.55))
        .padding(.top, 2)
    }

    private func legendItem(_ image: Image, _ color: Color, _ title: String) -> some View {
        HStack(spacing: 5) {
            image.font(.system(size: 7, weight: .black)).foregroundStyle(color)
            Text(title)
        }
    }

    // MARK: Stav a akce

    @ViewBuilder private var status: some View {
        if let s = store.state, !running {
            if s.career.gameStatus == "in_match", let match = s.activeMatchId {
                stopCard(icon: "target", title: "Rozehraný zápas", subtitle: "Čas stojí, dokud ho nedohraješ.", button: "Pokračovat v zápase") {
                    dismiss()
                    store.playingMatch = match
                }
            } else if let d = s.pendingDecision {
                stopCard(
                    icon: d.type == "round" ? "target" : "exclamationmark.circle.fill",
                    title: d.tournament?.name ?? d.title,
                    subtitle: subtitle(d),
                    button: d.type == "round" ? "K zápasu" : "Rozhodnout"
                ) {
                    dismiss()
                    onDecision()
                }
            } else {
                actions(s)
            }
        } else {
            HStack(spacing: 10) {
                ProgressView()
                Text("Ubíhá čas…").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
        }
    }

    private func actions(_ s: CareerState) -> some View {
        VStack(spacing: 12) {
            if !s.upcomingEvents.isEmpty { upcoming(s) }
            Button {
                Task {
                    if let t = target { await travel("until", until: Self.key(t)) } else { await travel("next_event") }
                }
            } label: {
                primaryLabel(primaryTitle(s), icon: "forward.fill")
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                secondary("+1 den", icon: "sun.max.fill") { Task { await travel("day") } }
                secondary("K turnaji", icon: "trophy.fill") { Task { await travel("next_tournament") } }
            }

            if let error = store.error {
                Text(error).font(.footnote).foregroundStyle(.red.opacity(0.9)).multilineTextAlignment(.center)
            }
        }
    }

    private func upcoming(_ s: CareerState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CO TĚ ČEKÁ")
                .font(.system(size: 12, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.white.opacity(0.42))
            ForEach(s.upcomingEvents.prefix(3)) { e in
                HStack(spacing: 10) {
                    Image(systemName: Self.symbol(e.type))
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(e.type == "round" ? Theme.brand : .white.opacity(0.6))
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(e.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                        Text(CareerText.date(e.date)).font(.caption).foregroundStyle(.white.opacity(0.45))
                    }
                    Spacer(minLength: 4)
                    Text(e.inDays == 0 ? "dnes" : "za \(e.inDays) \(Self.dayWord(e.inDays))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func primaryTitle(_ s: CareerState) -> String {
        if let t = target { return "Posunout na \(Self.short.string(from: t))" }
        // Čas se zastaví na prvním turnaji, kam jsi přihlášený, nebo na události, která čeká na tebe
        let today = s.career.currentGameDate
        let tournament = s.registrations.map(\.startDate).filter { $0 >= today }.min()
        let decision = s.upcomingEvents.first(where: \.requiresDecision)
        if let tournament, decision.map({ tournament <= $0.date }) ?? true,
           let from = CareerText.gameDate(today), let to = CareerText.gameDate(tournament) {
            let n = Self.cal.dateComponents([.day], from: from, to: to).day ?? 0
            return n <= 0 ? "Až k zápasu" : "Až k turnaji · \(n) \(Self.dayWord(n))"
        }
        guard let stop = decision else { return "Pokračovat" }
        if stop.type == "round" { return "Až k zápasu" }
        return stop.inDays <= 0 ? "Pokračovat" : "Posunout o \(stop.inDays) \(Self.dayWord(stop.inDays))"
    }

    private func primaryLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .lineLimit(1)
            .foregroundStyle(Theme.onAccent)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Theme.brand, in: Capsule())
            .contentShape(Capsule())
    }

    private func secondary(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .glassEffect(.regular.interactive(), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func stopCard(icon: String, title: String, subtitle: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 48, height: 48)
                    .background(Theme.brand, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("ČAS SE ZASTAVIL")
                        .font(.system(size: 11, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.42))
                    Text(title).font(.headline).foregroundStyle(.white).lineLimit(1)
                    Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.6)).lineLimit(2)
                }
            }
            Button(action: action) {
                primaryLabel(button, icon: "arrow.right")
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Theme.brand.opacity(0.55), lineWidth: 1.2)
        }
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    private func subtitle(_ d: CareerState.Decision) -> String {
        if let m = d.match {
            let who = m.opponent.map { " proti \($0.name)" } ?? ""
            return m.round + who
        }
        return d.title
    }

    // MARK: Posun

    private func travel(_ mode: String, until: String? = nil) async {
        guard !running, let from = shown, let before = store.state else { return }
        // Co čekalo před posunem: při ubíhání dnů se to ukáže jako míjené události
        let passing = before.upcomingEvents.compactMap { e -> Trip.Passing? in
            guard let d = CareerText.gameDate(e.date), d > from else { return nil }
            return Trip.Passing(id: e.id, date: d, title: e.title, isMatch: e.type == "round")
        }
        withAnimation(.snappy) { running = true; travelled = 0; landed = false }
        await store.advance(mode, until: until)
        guard let s = store.state, let to = CareerText.gameDate(s.career.currentGameDate), to > from else {
            withAnimation { running = false }
            return
        }
        absorb(s)
        let total = Self.cal.dateComponents([.day], from: from, to: to).day ?? 0
        withAnimation(.smooth(duration: 0.35)) {
            trip = Trip(from: from, to: to, total: total, passing: passing.filter { $0.date <= to })
        }
        try? await Task.sleep(for: .seconds(0.55))

        // Pomalý rozjezd, rychlý střed, pomalé dobrzdění
        let base = total <= 7 ? 0.38 : max(0.03, 3.0 / Double(total))
        var day = from
        for i in 0..<total {
            let t = Double(i) / Double(max(total - 1, 1))
            let delay = base * (0.55 + 1.1 * (1 - sin(.pi * t)))
            try? await Task.sleep(for: .seconds(delay))
            day = Self.cal.date(byAdding: .day, value: 1, to: day) ?? to
            withAnimation(.easeOut(duration: min(0.32, max(0.1, delay)))) {
                shown = day
                month = Self.startOfMonth(day)
                travelled = i + 1
            }
            tick += 1
        }
        try? await Task.sleep(for: .seconds(0.25))
        withAnimation(.spring(duration: 0.6, bounce: 0.45)) {
            shown = to
            month = Self.startOfMonth(to)
            target = nil
            landed = true
            running = false
        }
        arrived += 1
    }

    private func sync() {
        guard let s = store.state, let today = CareerText.gameDate(s.career.currentGameDate) else { return }
        shown = today
        if month == nil { month = Self.startOfMonth(today) }
        absorb(s)
    }

    /// Události ze stavu se přidají ke značkám v kalendáři (staré zůstanou, ať je vidět, co uběhlo).
    private func absorb(_ s: CareerState) {
        for t in s.registrations {
            for day in Self.range(t.startDate, t.endDate) {
                markers[day] = Marker(color: CareerText.tierColor(t.tier), title: t.name, isMatch: false)
            }
        }
        for e in s.upcomingEvents {
            let isMatch = e.type == "round"
            if isMatch || markers[e.date] == nil {
                markers[e.date] = Marker(color: isMatch ? Theme.brand : .white.opacity(0.6), title: e.title, isMatch: isMatch)
            }
        }
        if let d = s.pendingDecision, d.type == "round" {
            markers[d.date] = Marker(color: Theme.brand, title: d.tournament?.name ?? d.title, isMatch: true)
        }
    }

    private func flip(_ by: Int) {
        guard let m = month, let next = Self.cal.date(byAdding: .month, value: by, to: m) else { return }
        withAnimation(.snappy) { month = next }
    }

    private func canPick(_ day: Date) -> Bool {
        guard !running, store.isIdle, let today = shown, day > today else { return false }
        let days = Self.cal.dateComponents([.day], from: today, to: day).day ?? 0
        return days <= 400
    }

    /// Dny zobrazeného měsíce, zarovnané od pondělí (nil = prázdné místo).
    private var days: [Date?] {
        guard let month, let range = Self.cal.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = Self.cal.component(.weekday, from: month) // 1 = neděle
        let lead = (weekday + 5) % 7
        var out: [Date?] = Array(repeating: nil, count: lead)
        for d in range {
            out.append(Self.cal.date(byAdding: .day, value: d - 1, to: month))
        }
        while out.count % 7 != 0 { out.append(nil) }
        return out
    }

    // MARK: Pomocné

    private static let cs = Locale(identifier: "cs_CZ")

    private static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = cs
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = format
        return f
    }

    private static let long = formatter("EEEE d. MMMM")
    private static let short = formatter("d. MMMM")
    private static let monthTitle = formatter("LLLL yyyy")
    private static let keyFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static func key(_ date: Date) -> String { keyFormat.string(from: date) }

    private static func startOfMonth(_ date: Date) -> Date {
        cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? date
    }

    private static func range(_ start: String, _ end: String) -> [String] {
        guard let s = CareerText.gameDate(start), let e = CareerText.gameDate(end), s <= e else { return [start] }
        var out: [String] = []
        var d = s
        while d <= e, out.count < 31 {
            out.append(key(d))
            d = cal.date(byAdding: .day, value: 1, to: d) ?? e.addingTimeInterval(1)
        }
        return out
    }

    private static func dayWord(_ n: Int) -> String {
        switch n {
        case 1: "den"
        case 2...4: "dny"
        default: "dní"
        }
    }

    private static func symbol(_ type: String) -> String {
        switch type {
        case "round": "target"
        case "tournament_start": "trophy.fill"
        case "season_end": "flag.checkered"
        default: "calendar"
        }
    }
}

/// Jeden posun času: odkud, kam a co se cestou minulo.
struct Trip: Equatable {
    struct Passing: Equatable, Identifiable {
        var id: Int
        var date: Date
        var title: String
        var isMatch: Bool
    }
    var from: Date
    var to: Date
    var total: Int
    var passing: [Passing]
}

/// Trhací kalendář: listy dnů odlétají, dole běží časová osa a míjené události.
/// Po dojezdu se cílový den rozzáří.
struct CareerTravelStage: View {
    let trip: Trip
    let day: Date
    let travelled: Int
    let landed: Bool

    private var progress: Double { trip.total == 0 ? 1 : Double(travelled) / Double(trip.total) }

    var body: some View {
        VStack(spacing: 22) {
            Text(landed ? "JSI TADY" : "UBÍHÁ ČAS")
                .font(.system(size: 13, weight: .heavy))
                .kerning(2.5)
                .foregroundStyle(landed ? Theme.brand : .white.opacity(0.45))
                .contentTransition(.opacity)
                .padding(.top, 18)

            pad
                .padding(.vertical, 8)

            Text("+\(travelled) \(Self.dayWord(travelled))")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .monospacedDigit()

            timeline
            ticker
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Blok s listy

    private var pad: some View {
        ZStack {
            // Záře za blokem, po dojezdu zesílí
            Circle()
                .fill(Theme.brand.opacity(landed ? 0.45 : 0.12))
                .frame(width: 300, height: 300)
                .blur(radius: 70)
                .scaleEffect(landed ? 1.15 : 0.9)

            // Spodní listy bloku
            ForEach(0..<3) { i in
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color(white: 0.82 - Double(i) * 0.1))
                    .frame(width: 236, height: 276)
                    .offset(y: CGFloat(i + 1) * 7)
                    .scaleEffect(1 - CGFloat(i + 1) * 0.035)
                    .zIndex(-Double(i + 1))
            }

            CalendarSheet(day: day, highlight: landed)
                .id(Self.key(day))
                .transition(.asymmetric(insertion: .identity, removal: .tearOff))
                .zIndex(Double(travelled))

            rings
                .offset(y: -138)
                .zIndex(1000)
        }
        .frame(height: 300)
        .scaleEffect(landed ? 1.04 : 1)
    }

    private var rings: some View {
        HStack(spacing: 120) {
            ForEach(0..<2) { _ in
                Capsule()
                    .fill(LinearGradient(colors: [Color(white: 0.75), Color(white: 0.35)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 12, height: 30)
                    .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
            }
        }
    }

    // MARK: Časová osa

    private var timeline: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.1)).frame(height: 6)
                    Capsule()
                        .fill(Theme.brand)
                        .frame(width: max(6, w * progress), height: 6)
                        .shadow(color: Theme.brand.opacity(0.6), radius: 6)
                    ForEach(trip.passing) { p in
                        let x = w * fraction(p.date)
                        Circle()
                            .fill(fraction(p.date) <= progress ? (p.isMatch ? Theme.brand : .white) : .white.opacity(0.25))
                            .frame(width: p.isMatch ? 12 : 8, height: p.isMatch ? 12 : 8)
                            .overlay { if p.isMatch { Circle().strokeBorder(.black, lineWidth: 2) } }
                            .offset(x: x - (p.isMatch ? 6 : 4))
                    }
                }
                .frame(height: 14)
            }
            .frame(height: 14)
            HStack {
                Text(Self.short.string(from: trip.from))
                Spacer()
                Text(Self.short.string(from: trip.to))
                    .foregroundStyle(landed ? Theme.brand : .white.opacity(0.5))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
        }
        .padding(.horizontal, 8)
    }

    private func fraction(_ date: Date) -> Double {
        guard trip.total > 0 else { return 1 }
        let d = Self.cal.dateComponents([.day], from: trip.from, to: date).day ?? 0
        return min(1, max(0, Double(d) / Double(trip.total)))
    }

    // MARK: Míjené události

    private var ticker: some View {
        let passed = trip.passing.filter { $0.date <= day }.suffix(3)
        return VStack(spacing: 8) {
            ForEach(Array(passed)) { p in
                HStack(spacing: 10) {
                    Image(systemName: p.isMatch ? "target" : "checkmark.circle.fill")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(p.isMatch ? Theme.brand : .white.opacity(0.5))
                    Text(p.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(Self.short.string(from: p.date))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(.snappy, value: passed.map(\.id))
        .frame(minHeight: 40, alignment: .top)
    }

    // MARK: Pomocné

    private static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private static let short: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "EEE d. M."
        return f
    }()

    private static func key(_ date: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    private static func dayWord(_ n: Int) -> String {
        switch n {
        case 1: "den"
        case 2...4: "dny"
        default: "dní"
        }
    }
}

/// Jeden list trhacího kalendáře.
private struct CalendarSheet: View {
    let day: Date
    let highlight: Bool

    var body: some View {
        VStack(spacing: 0) {
            Text(Self.month.string(from: day).uppercased(with: Locale(identifier: "cs_CZ")))
                .font(.system(size: 20, weight: .black))
                .kerning(3)
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 64)
                .background(Theme.brand)
            Spacer(minLength: 0)
            Text("\(Self.cal.component(.day, from: day))")
                .font(.system(size: 120, weight: .black, design: .rounded))
                .foregroundStyle(.black)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(Self.weekday.string(from: day))
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.black.opacity(0.45))
            Spacer(minLength: 0)
            Text(String(Self.cal.component(.year, from: day)))
                .font(.caption.weight(.bold))
                .foregroundStyle(.black.opacity(0.3))
                .padding(.bottom, 14)
        }
        .frame(width: 236, height: 276)
        .background(Color(white: 0.97))
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(highlight ? Theme.brand : .clear, lineWidth: 4)
        }
        .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
    }

    private static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = format
        return f
    }

    private static let month = formatter("LLLL")
    private static let weekday = formatter("EEEE")
}

/// List se utrhne: překlopí se dozadu přes horní hranu a zmizí.
private struct TearOff: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(-110 * progress), axis: (x: 1, y: 0.15, z: 0), anchor: .top, perspective: 0.6)
            .offset(y: -40 * progress)
            .opacity(1 - progress)
    }
}

private extension AnyTransition {
    static var tearOff: AnyTransition {
        .modifier(active: TearOff(progress: 1), identity: TearOff(progress: 0))
    }
}

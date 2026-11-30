import SwiftUI

// Dosimulování zápasu: nejdřív předpověď z modelu (sheet), pak výsledek s postupně odkrývanými legy.
// Ty jsi vždy žlutý (značka Dartiqo), soupeř bílý. Barva nese jen informaci, kdo leg vyhrál.

private let mine = Theme.brand
private let theirs = Color.white.opacity(0.78)

// MARK: - Předpověď

/// Sheet před dosimulováním: šance na výhru a nejčastější výsledky z 400 simulací od aktuálního skóre.
struct CareerSimulateSheet: View {
    let careerID: String
    let matchID: Int
    var onSimulate: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var match: CareerMatch?
    @State private var forecast: CareerForecast?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    if let forecast, let match {
                        odds(forecast, match)
                        outcomes(forecast)
                        model(forecast, match)
                    } else if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(MatchColors.coral)
                    } else {
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Počítám 400 simulací od aktuálního skóre…")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity, minHeight: 260)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) { actions }
            .background(MatchColors.background.ignoresSafeArea())
            .foregroundStyle(.white)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground(MatchColors.background)
        .preferredColorScheme(.dark)
        .task { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Dosimulovat zápas")
                .font(AppFont.title(30))
            if let match {
                Text(verbatim: [match.round, scoreNow(match)].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    private func odds(_ f: CareerForecast, _ m: CareerMatch) -> some View {
        let me = m.players.first { $0.id == m.userPlayerId }
        let them = m.players.first { $0.id != m.userPlayerId }
        let p = f.winProbability
        return VStack(spacing: 14) {
            HStack(alignment: .bottom) {
                side(name: "Ty", photo: me?.photo, isUser: true, value: p, alignment: .leading)
                Spacer()
                side(name: them?.name ?? "Soupeř", photo: them?.photo, isUser: false, value: 1 - p, alignment: .trailing)
            }
            GeometryReader { geo in
                HStack(spacing: 3) {
                    Capsule().fill(mine).frame(width: max(6, (geo.size.width - 3) * p))
                    Capsule().fill(theirs)
                }
            }
            .frame(height: 12)
            .accessibilityElement()
            .accessibilityLabel("Šance na výhru \(percent(p))")
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func side(name: String, photo: String?, isUser: Bool, value: Double, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 8) {
            HStack(spacing: 8) {
                if alignment == .trailing { Text(name).font(.subheadline.weight(.semibold)).lineLimit(1) }
                CareerAvatar(name: name, photo: photo, isUser: isUser, size: 30)
                if alignment == .leading { Text(name).font(.subheadline.weight(.semibold)).lineLimit(1) }
            }
            Text(verbatim: percent(value))
                .font(AppFont.display(44))
                .monospacedDigit()
                .foregroundStyle(isUser ? mine : theirs)
                .contentTransition(.numericText())
        }
    }

    private func outcomes(_ f: CareerForecast) -> some View {
        let top = Array(f.outcomes.prefix(5))
        let peak = top.map(\.probability).max() ?? 1
        return VStack(alignment: .leading, spacing: 12) {
            Text(f.sets ? "Nejčastější výsledky v setech" : "Nejčastější výsledky")
                .font(.headline)
            VStack(spacing: 8) {
                ForEach(top, id: \.self) { o in
                    HStack(spacing: 12) {
                        Text(verbatim: "\(o.me) : \(o.them)")
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .frame(width: 56, alignment: .leading)
                        GeometryReader { geo in
                            Capsule()
                                .fill(o.isWin ? mine : theirs.opacity(0.55))
                                .frame(width: max(6, geo.size.width * o.probability / peak))
                        }
                        .frame(height: 10)
                        Text(verbatim: percent(o.probability))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 44, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func model(_ f: CareerForecast, _ m: CareerMatch) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Podle čeho model počítá").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    Text("")
                    Text("Ty").font(.caption).foregroundStyle(mine)
                    Text("Soupeř").font(.caption).foregroundStyle(theirs)
                }
                GridRow {
                    Text("Průměr hráče").foregroundStyle(.white.opacity(0.7))
                    Text(number(f.mySkill)).monospacedDigit()
                    Text(number(f.theirSkill)).monospacedDigit()
                }
                GridRow {
                    Text("Očekávaný průměr").foregroundStyle(.white.opacity(0.7))
                    Text(number(f.myAverage)).monospacedDigit()
                    Text(number(f.theirAverage)).monospacedDigit()
                }
                GridRow {
                    Text("Checkout").foregroundStyle(.white.opacity(0.7))
                    Text(verbatim: number(f.myCheckout) + " %").monospacedDigit()
                    Text(verbatim: number(f.theirCheckout) + " %").monospacedDigit()
                }
            }
            .font(.subheadline)
            Text("\(f.runs) simulací od aktuálního skóre. Každá návštěva se losuje kolem průměru hráče, šipky na double podle checkout %. Do toho forma dne, forma v legu a tlak v rozhodujícím legu. Výsledek dosimulování je jeden takový náhodný průběh.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                dismiss()
                onSimulate()
            } label: {
                Label("Dosimulovat", systemImage: "forward.end.fill")
                    .font(.headline)
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(mine).interactive(), in: Capsule())
            Button("Hrát dál") { dismiss() }
                .font(.headline)
                .foregroundStyle(.white.opacity(0.8))
                .frame(minHeight: 40)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .background(MatchColors.background.ignoresSafeArea(edges: .bottom))
    }

    private func scoreNow(_ m: CareerMatch) -> String? {
        guard let me = m.players.first(where: { $0.id == m.userPlayerId }),
              let them = m.players.first(where: { $0.id != m.userPlayerId }) else { return nil }
        if m.setsToWin > 1 { return "sety \(me.sets) : \(them.sets), legy \(me.legs) : \(them.legs)" }
        return "legy \(me.legs) : \(them.legs)"
    }

    /// Z 400 simulací nejde poctivě říct 0 % ani 100 %.
    private func percent(_ v: Double) -> String {
        if v < 0.005 { return "<1 %" }
        if v > 0.995 { return ">99 %" }
        return "\(Int((v * 100).rounded())) %"
    }

    private func number(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }

    private func load() async {
        guard let api = CareerAPI() else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do {
            async let m = api.match(careerID, match: matchID)
            async let f = api.forecast(careerID, match: matchID)
            let (mm, ff) = try await (m, f)
            withAnimation(.snappy) {
                match = mm
                forecast = ff
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Výsledek

/// Výsledek dosimulovaného zápasu. S `animate` se legy odkrývají jeden po druhém a skóre se načítá.
struct CareerMatchResult: View {
    let match: CareerMatch
    var animate = false
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = 0
    @State private var selected: Int?
    @State private var done = false

    private var userID: Int? {
        match.userPlayerId ?? match.userSlot.flatMap { match.players.indices.contains($0) ? match.players[$0].id : nil }
    }
    private var won: Bool { match.winnerId != nil && match.winnerId == userID }
    private var legs: [CareerMatch.SimLeg] { match.simulation?.legs ?? [] }
    private var userIsP1: Bool { match.result?.p1.id == userID }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    hero
                    if !legs.isEmpty { tape }
                    if done || legs.isEmpty {
                        stats.transition(.opacity.combined(with: .move(edge: .bottom)))
                        footnote
                    }
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) {
                Button(action: done || legs.isEmpty ? onClose : skip) {
                    Label(done || legs.isEmpty ? "Zpět do kariéry" : "Přeskočit", systemImage: done || legs.isEmpty ? "trophy.fill" : "forward.fill")
                        .font(.headline)
                        .foregroundStyle((done || legs.isEmpty) && won ? Color.black : .white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect((done || legs.isEmpty) && won ? .regular.tint(mine).interactive() : .regular.interactive(), in: Capsule())
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .background(background.ignoresSafeArea())
            .foregroundStyle(.white)
            .navigationTitle(match.round ?? "Zápas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít", systemImage: "xmark", action: onClose) } }
            .sensoryFeedback(trigger: revealed) { _, new in
                guard new > 0, legs.indices.contains(new - 1), legs[new - 1].simulated else { return nil }
                return legs[new - 1].winnerId == userID ? .impact(weight: .medium) : .impact(weight: .light)
            }
            .sensoryFeedback(won ? .success : .error, trigger: done) { _, new in new && animate }
        }
        .preferredColorScheme(.dark)
        .task { await play() }
    }

    private var background: some View {
        ZStack(alignment: .top) {
            MatchColors.background
            LinearGradient(
                colors: [(won ? mine : MatchColors.coral).opacity(done || !animate ? 0.30 : 0.10), .clear],
                startPoint: .top, endPoint: .center
            )
            .animation(.easeInOut(duration: 0.8), value: done)
        }
    }

    // MARK: Hero

    private var hero: some View {
        let me = userIsP1 ? match.result?.p1 : match.result?.p2
        let them = userIsP1 ? match.result?.p2 : match.result?.p1
        let score = currentScore
        return VStack(spacing: 18) {
            Label(match.simulation?.resumed == true ? "Dosimulováno od rozehraného skóre" : "Simulovaný zápas", systemImage: "dice.fill")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.1), in: Capsule())
            Text(done || !animate ? (won ? "Výhra" : "Prohra") : "Simuluji…")
                .font(AppFont.display(38))
                .contentTransition(.opacity)
            HStack(alignment: .center, spacing: 0) {
                player(name: "Ty", photo: me?.photo, isUser: true)
                Spacer(minLength: 8)
                HStack(spacing: 10) {
                    Text("\(score.0)").foregroundStyle(mine)
                    Text(":").foregroundStyle(.white.opacity(0.4))
                    Text("\(score.1)").foregroundStyle(theirs)
                }
                .font(AppFont.display(64))
                .monospacedDigit()
                .contentTransition(.numericText())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Skóre \(score.0) : \(score.1)")
                Spacer(minLength: 8)
                player(name: them?.name ?? "Soupeř", photo: them?.photo, isUser: false)
            }
            Text(verbatim: [match.tournament, match.setsToWin > 1 ? "v setech" : nil].compactMap { $0 }.joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private func player(name: String, photo: String?, isUser: Bool) -> some View {
        VStack(spacing: 8) {
            CareerAvatar(name: name, photo: photo, isUser: isUser, size: 64)
            Text(name)
                .font(.footnote.weight(.semibold))
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .frame(width: 92)
    }

    /// Skóre podle odkrytých legů (sety, nebo legy).
    private var currentScore: (Int, Int) {
        guard animate, !done, !legs.isEmpty else {
            let me = userIsP1 ? match.result?.p1 : match.result?.p2
            let them = userIsP1 ? match.result?.p2 : match.result?.p1
            return match.setsToWin > 1 ? (me?.sets ?? 0, them?.sets ?? 0) : (me?.legs ?? 0, them?.legs ?? 0)
        }
        let shown = legs.prefix(revealed)
        if match.setsToWin > 1 {
            var sets = (0, 0)
            for set in Set(shown.map(\.set)) {
                let inSet = shown.filter { $0.set == set }
                let mine = inSet.filter { $0.winnerId == userID }.count
                if mine >= match.legsToWin { sets.0 += 1 } else if inSet.count - mine >= match.legsToWin { sets.1 += 1 }
            }
            return sets
        }
        let m = shown.filter { $0.winnerId == userID }.count
        return (m, shown.count - m)
    }

    // MARK: Průběh

    private var tape: some View {
        let sets = Dictionary(grouping: legs.indices, by: { legs[$0].set })
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Průběh zápasu").font(.headline)
                Spacer()
                HStack(spacing: 12) {
                    legend(mine, "Ty")
                    legend(theirs, "Soupeř")
                }
                .font(.caption)
            }
            ForEach(sets.keys.sorted(), id: \.self) { set in
                VStack(alignment: .leading, spacing: 8) {
                    if match.setsToWin > 1 {
                        Text("Set \(set)").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 48), spacing: 6)], alignment: .leading, spacing: 6) {
                        ForEach(sets[set] ?? [], id: \.self) { i in tile(i) }
                    }
                }
            }
            detail
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 20)
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).foregroundStyle(.white.opacity(0.7))
        }
    }

    private func tile(_ i: Int) -> some View {
        let leg = legs[i]
        let shown = i < revealed
        let isMine = leg.winnerId == userID
        return Button {
            withAnimation(.snappy) { selected = i }
        } label: {
            if !shown {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .frame(maxWidth: .infinity, minHeight: 46)
            } else {
            VStack(spacing: 2) {
                Text("\(leg.darts)")
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                Text("šip.").font(.system(size: 9, weight: .medium, design: .rounded)).opacity(0.7)
            }
            .foregroundStyle(isMine ? Color.black : Color.black.opacity(0.85))
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(isMine ? mine : theirs, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                if !leg.simulated {
                    // Leg odehraný v aplikaci
                    RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.black.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])).padding(3)
                }
                if selected == i {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white, lineWidth: 2).padding(-3)
                }
            }
            .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .buttonStyle(.plain)
        .disabled(!shown)
        .accessibilityLabel("Leg \(leg.leg), \(isMine ? "vyhrál jsi" : "vyhrál soupeř"), \(leg.darts) šipek, checkout \(leg.checkout)")
    }

    @ViewBuilder private var detail: some View {
        let i = selected ?? (revealed > 0 ? revealed - 1 : nil)
        if let i, legs.indices.contains(i), i < revealed {
            let leg = legs[i]
            let isMine = leg.winnerId == userID
            let myAvg = userIsP1 ? leg.p1Average : leg.p2Average
            let theirAvg = userIsP1 ? leg.p2Average : leg.p1Average
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "Leg \(leg.leg): " + (isMine ? "vyhrál jsi" : "vyhrál soupeř") + (leg.simulated ? "" : " (odehráno v aplikaci)"))
                    .font(.subheadline.weight(.semibold))
                Text(verbatim: "\(leg.darts) šipek, checkout \(leg.checkout), \(isMine ? "soupeři" : "tobě") zbylo \(leg.left). Průměr v legu: ty \(avg(myAvg)), soupeř \(avg(theirAvg)).")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.65))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .id(i)
            .transition(.opacity)
        }
    }

    // MARK: Statistiky

    private var stats: some View {
        let me = userIsP1 ? match.simulation?.p1 : match.simulation?.p2
        let them = userIsP1 ? match.simulation?.p2 : match.simulation?.p1
        let side = (userIsP1 ? match.result?.p1 : match.result?.p2, userIsP1 ? match.result?.p2 : match.result?.p1)
        return VStack(alignment: .leading, spacing: 16) {
            Text("Statistiky").font(.headline)
            if let me, let them {
                compare("Průměr", me.average, them.average, format: avg)
                compare("Prvních 9", me.first9, them.first9, format: avg)
                compare("180", Double(me.s180), Double(them.s180), format: int)
                compare("140+", Double(me.s140), Double(them.s140), format: int)
                compare("100+", Double(me.s100), Double(them.s100), format: int)
                compare("Nejvyšší checkout", me.highCheckout.map(Double.init), them.highCheckout.map(Double.init), format: int)
                compare("Checkout", me.checkoutPct, them.checkoutPct, format: { v in v.map { pct($0) } ?? "–" },
                        caption: ("\(me.checkoutHits)/\(me.checkoutAttempts)", "\(them.checkoutHits)/\(them.checkoutAttempts)"))
                compare("Nejlepší leg", me.bestLeg.map(Double.init), them.bestLeg.map(Double.init), format: { v in v.map { "\(Int($0)) šip." } ?? "–" }, lowerIsBetter: true)
            } else {
                compare("Průměr", side.0?.average, side.1?.average, format: avg)
                compare("180", side.0?.s180.map(Double.init), side.1?.s180.map(Double.init), format: int)
                compare("Nejvyšší checkout", side.0?.highCheckout.map(Double.init), side.1?.highCheckout.map(Double.init), format: int)
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 20)
    }

    /// Řádek srovnání: tvoje hodnota vlevo, soupeřova vpravo, pruhy rostou od středu. Lepší hodnota je zvýrazněná.
    private func compare(_ title: String, _ a: Double?, _ b: Double?, format: (Double?) -> String, caption: (String, String)? = nil, lowerIsBetter: Bool = false) -> some View {
        let x = a ?? 0
        let y = b ?? 0
        let total = max(x + y, 0.0001)
        let shareA = lowerIsBetter ? (x > 0 && y > 0 ? y / total : (x > 0 ? 1 : 0)) : x / total
        let shareB = lowerIsBetter ? (x > 0 && y > 0 ? x / total : (y > 0 ? 1 : 0)) : y / total
        let aBetter = lowerIsBetter ? (a != nil && (b == nil || x < y)) : x > y
        let bBetter = lowerIsBetter ? (b != nil && (a == nil || y < x)) : y > x
        return VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(format(a)).font(.body.weight(aBetter ? .bold : .regular)).monospacedDigit()
                    if let caption { Text(caption.0).font(.caption2).foregroundStyle(.white.opacity(0.5)).monospacedDigit() }
                }
                Spacer()
                Text(title).font(.caption).foregroundStyle(.white.opacity(0.6))
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(format(b)).font(.body.weight(bBetter ? .bold : .regular)).monospacedDigit()
                    if let caption { Text(caption.1).font(.caption2).foregroundStyle(.white.opacity(0.5)).monospacedDigit() }
                }
            }
            GeometryReader { geo in
                let half = (geo.size.width - 4) / 2
                HStack(spacing: 4) {
                    ZStack(alignment: .trailing) {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule().fill(mine.opacity(aBetter ? 1 : 0.5)).frame(width: half * shareA)
                    }
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule().fill(theirs.opacity(bBetter ? 1 : 0.5)).frame(width: half * shareB)
                    }
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): ty \(format(a)), soupeř \(format(b))")
    }

    private var footnote: some View {
        Text(match.simulation != nil
             ? "Simulace návštěva po návštěvě podle atributů, formy a tlaku. Šipky odehrané v aplikaci jsou ve statistikách započítané, jejich legy mají čárkovaný okraj."
             : "Výsledek spočítala simulace podle atributů hráčů.")
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.5))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)
    }

    // MARK: Animace

    private func play() async {
        let played = legs.prefix { !$0.simulated }.count
        guard animate, !reduceMotion, !legs.isEmpty else {
            revealed = legs.count
            done = true
            return
        }
        revealed = played
        try? await Task.sleep(for: .milliseconds(500))
        let step = min(0.45, 7.0 / Double(max(1, legs.count - played)))
        while revealed < legs.count, !done {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { revealed += 1 }
            try? await Task.sleep(for: .seconds(step))
        }
        finish()
    }

    private func skip() { finish() }

    private func finish() {
        guard !done else { return }
        withAnimation(.snappy) {
            revealed = legs.count
            done = true
        }
    }

    private func avg(_ v: Double?) -> String { v.map { String(format: "%.1f", $0).replacingOccurrences(of: ".", with: ",") } ?? "–" }
    private func pct(_ v: Double) -> String { String(format: "%.0f %%", v) }
    private func int(_ v: Double?) -> String { v.map { "\(Int($0))" } ?? "–" }
}

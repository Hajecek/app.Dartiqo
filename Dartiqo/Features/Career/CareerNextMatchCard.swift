import SwiftUI

/// Tvůj další zápas na přehledu: ty proti soupeři, srovnání a volba, jak ho odehrát.
struct CareerNextMatchCard: View {
    let decision: CareerState.Decision
    let match: CareerState.PendingMatch
    let state: CareerState
    /// Velké okno: větší hráči a tlačítka běžné šířky.
    var large = false
    @EnvironmentObject private var store: CareerStore

    var body: some View {
        VStack(alignment: .leading, spacing: large ? 24 : 18) {
            header
            versus
            if let op = match.opponent, let me = state.player?.attributes {
                VStack(spacing: large ? 16 : 12) {
                    VersusStat(title: "Průměr", mine: me.threeDartAverage, theirs: op.average, format: "%.1f")
                    VersusStat(title: "Checkout", mine: me.checkoutPct, theirs: op.checkoutPct, format: "%.0f %%")
                }
            }
            buttons
                .frame(maxWidth: large ? 440 : .infinity)
                .frame(maxWidth: .infinity)
        }
        .padding(large ? 24 : 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Theme.brand.opacity(0.55), lineWidth: 1.2)
        }
    }

    // MARK: Části

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("TVŮJ DALŠÍ ZÁPAS")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.42))
                if let t = decision.tournament {
                    NavigationLink(value: CareerRoute.tournament(t.id)) {
                        HStack(spacing: 6) {
                            Image(systemName: CareerText.tierSymbol(t.tier))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(CareerText.tierColor(t.tier))
                            Text(t.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(decision.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Text(when)
                .font(.caption.weight(.heavy))
                .textCase(.uppercase)
                .foregroundStyle(Theme.onAccent)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Theme.brand, in: Capsule())
        }
    }

    private var versus: some View {
        HStack(alignment: .top, spacing: 8) {
            if let p = state.player {
                side(name: p.lastName, first: p.firstName, country: p.country) {
                    CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: avatar)
                        .overlay { Circle().strokeBorder(Theme.brand, lineWidth: 2.5) }
                }
            }
            VStack(spacing: 6) {
                Text("VS")
                    .font(.system(size: large ? 40 : 26, weight: .black).width(.expanded))
                    .foregroundStyle(.white.opacity(0.9))
                Text(match.round)
                    .font(large ? .subheadline.weight(.semibold) : .caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(format)
                    .font(large ? .footnote.weight(.bold) : .caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.08), in: Capsule())
            }
            .frame(width: large ? 150 : 96)
            .padding(.top, 10)
            if let op = match.opponent {
                NavigationLink(value: CareerRoute.player(op.id)) {
                    side(name: lastName(op.name), first: firstName(op.name), country: op.country, rank: op.oom) {
                        CareerAvatar(name: op.name, photo: op.photo, size: avatar)
                    }
                }
                .buttonStyle(.plain)
            } else {
                side(name: "Neznámý", first: "Soupeř", country: nil) {
                    Image(systemName: "questionmark")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(width: avatar, height: avatar)
                        .background(.white.opacity(0.08), in: Circle())
                }
            }
        }
    }

    private var avatar: CGFloat { large ? 108 : 68 }

    private func side<A: View>(name: String, first: String, country: String?, rank: Int? = nil, @ViewBuilder avatar: () -> A) -> some View {
        VStack(spacing: 8) {
            avatar()
            VStack(spacing: 1) {
                Text(first)
                    .font(large ? .subheadline : .caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                Text(name)
                    .font(large ? .title2.weight(.bold) : .headline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(verbatim: [CareerText.flag(country), rank.map { "#\($0)" }].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "  "))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(minHeight: 16)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var buttons: some View {
        let main = decision.options.filter { $0.choice != "withdraw" }
        let withdraw = decision.options.first { $0.choice == "withdraw" }
        let canPlay = decision.options.contains { $0.choice == "play" && $0.available }
        return VStack(spacing: 8) {
            if large, main.count > 2 {
                // Hlavní volba nahoře, ostatní vedle sebe: celá karta se vejde nad lištu s časem
                choice(main[0], first: true, canPlay: canPlay)
                HStack(alignment: .top, spacing: 8) {
                    ForEach(main.dropFirst(), id: \.choice) { option in
                        VStack(spacing: 8) { choice(option, first: false, canPlay: canPlay) }
                    }
                }
            } else {
                ForEach(Array(main.enumerated()), id: \.element.choice) { index, option in
                    choice(option, first: index == 0, canPlay: canPlay)
                }
            }
            if let withdraw {
                Button(withdraw.label) {
                    Task { await store.decide(decision, withdraw.choice) }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.45))
                .padding(.top, 4)
                .disabled(!withdraw.available || store.busy)
            }
        }
    }

    @ViewBuilder
    private func choice(_ option: CareerState.Option, first: Bool, canPlay: Bool) -> some View {
        Button {
            // Simulace z přehledu běží jako živý přenos, ve kterém občas zavíráš sám
            if option.choice == "simulate", canPlay {
                Task { await store.simulateLive(decision) }
            } else {
                Task { await store.decide(decision, option.choice) }
            }
        } label: {
            Label(option.label, systemImage: option.choice == "play" ? "play.fill" : option.choice == "simulate" ? "forward.fill" : "arrow.right")
                .font(.headline)
                .lineLimit(large ? 1 : nil)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .foregroundStyle(first ? Theme.onAccent : .white)
                .background(first ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)), in: Capsule())
                .opacity(option.available && !store.busy ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .disabled(!option.available || store.busy)
        if let note = option.note, !option.available {
            Text(note).font(.caption).foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: Texty

    private var format: String {
        match.setsToWin > 1 ? "Na \(match.setsToWin) sety" : "Na \(match.legsToWin) legů"
    }

    private var when: String {
        guard let n = CareerText.days(from: state.career.currentGameDate, to: decision.date) else {
            return CareerText.date(decision.date, year: false)
        }
        return switch n {
        case ...0: "Dnes"
        case 1: "Zítra"
        default: "Za \(n) dní"
        }
    }

    private func firstName(_ full: String) -> String {
        full.split(separator: " ").dropLast().joined(separator: " ")
    }

    private func lastName(_ full: String) -> String {
        full.split(separator: " ").last.map(String.init) ?? full
    }
}

/// Srovnání jedné hodnoty: tvoje vlevo žlutě, soupeřova vpravo.
private struct VersusStat: View {
    let title: String
    let mine: Double
    let theirs: Double
    let format: String

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(String(format: format, mine))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(mine >= theirs ? Theme.brand : .white.opacity(0.7))
                Spacer()
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.42))
                Spacer()
                Text(String(format: format, theirs))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(theirs > mine ? .white : .white.opacity(0.7))
            }
            .monospacedDigit()
            GeometryReader { geo in
                let total = max(mine + theirs, 0.001)
                let left = max(6, (geo.size.width - 4) * mine / total)
                HStack(spacing: 4) {
                    Capsule().fill(Theme.brand).frame(width: left)
                    Capsule().fill(.white.opacity(0.22))
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): ty \(String(format: format, mine)), soupeř \(String(format: format, theirs))")
    }
}

/// Bez rozhodnutí: co tě čeká jako další (turnaj nebo zápas), soupeř se teprve určí.
struct CareerUpNextCard: View {
    let title: String
    let tier: String
    let detail: String
    let inDays: Int
    let tournamentID: Int?

    var body: some View {
        if let tournamentID {
            NavigationLink(value: CareerRoute.tournament(tournamentID)) { content }
                .buttonStyle(.plain)
        } else {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("CO TĚ ČEKÁ")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.42))
                Spacer()
                Text(when)
                    .font(.caption.weight(.heavy))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Theme.brand, in: Capsule())
            }
            HStack(spacing: 14) {
                Image(systemName: tier.isEmpty ? "target" : CareerText.tierSymbol(tier))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(tier.isEmpty ? Theme.brand : CareerText.tierColor(tier))
                    .frame(width: 54, height: 54)
                    .background((tier.isEmpty ? Theme.brand : CareerText.tierColor(tier)).opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if tournamentID != nil {
                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.35))
                }
            }
            HStack(spacing: 10) {
                Image(systemName: "person.fill.questionmark")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.5))
                Text("Soupeře určí los.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var when: String {
        switch inDays {
        case ...0: "Dnes"
        case 1: "Zítra"
        default: "Za \(inDays) dní"
        }
    }
}

extension CareerText {
    /// Počet dní mezi dvěma daty ve tvaru RRRR-MM-DD.
    static func days(from: String, to: String) -> Int? {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        guard let a = f.date(from: String(from.prefix(10))), let b = f.date(from: String(to.prefix(10))) else { return nil }
        return Calendar(identifier: .gregorian).dateComponents([.day], from: a, to: b).day
    }
}

import SwiftUI

// MARK: - Daily Duel: výběr výzvy

/// Nový Daily Duel: výzva dne nebo vlastní výběr, vzkaz. Oba hrají nezávisle do 24 hodin.
struct SocialChatDuelSheet: View {
    let other: SocialAuthor
    var rematchOf: String? = nil
    var onSend: (_ challenge: String?, _ message: String) async -> String?
    var onClose: () -> Void

    /// `nil` = výzva dne (určí server).
    @State private var challenge: String?
    @State private var message = ""
    @State private var sending = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        SocialAvatar(author: other, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Daily Duel s \(other.first.isEmpty ? other.displayName : other.first)")
                                .font(.headline)
                            Text("Každý hraje sám, skóre počítá server")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Výzva") {
                    row(key: nil, title: "Výzva dne", icon: "sparkles", subtitle: "Stejná pro všechny, mění se o půlnoci")
                    ForEach(SocialDuelChallenge.keys, id: \.key) { item in
                        row(key: item.key, title: item.title, icon: item.icon, subtitle: nil)
                    }
                }
                Section("Vzkaz") {
                    TextField("Nepovinný vzkaz", text: $message, axis: .vertical)
                        .lineLimit(1...3)
                }
                Section {
                    Button(action: send) {
                        HStack {
                            Spacer()
                            if sending {
                                ProgressView().tint(.black)
                            } else {
                                Label("Poslat duel", systemImage: "target").font(.headline)
                            }
                            Spacer()
                        }
                        .foregroundStyle(.black)
                        .frame(minHeight: 44)
                    }
                    .listRowBackground(Theme.brand)
                    .disabled(sending)
                } header: {
                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.red)
                            .textCase(nil)
                    }
                } footer: {
                    Text("Duel platí 24 hodin. Každý má jeden pokus a náhozy zapisuje průběžně, výsledek soupeře uvidíš, až sám dohraješ. Kdo nestihne dohrát, prohrává.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.06))
            .navigationTitle("Daily Duel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
        .sensoryFeedback(.selection, trigger: challenge)
    }

    private func row(key: String?, title: String, icon: String, subtitle: String?) -> some View {
        Button { challenge = key } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.body.weight(.bold))
                    .foregroundStyle(challenge == key ? .black : Theme.brand)
                    .frame(width: 34, height: 34)
                    .background(challenge == key ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Theme.brand.opacity(0.15)),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.body.weight(.semibold)).foregroundStyle(.white)
                    if let subtitle {
                        Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.5))
                    }
                }
                Spacer()
                if challenge == key {
                    Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Theme.brand)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(challenge == key ? .isSelected : [])
    }

    private func send() {
        guard !sending else { return }
        sending = true
        error = nil
        Task {
            let failure = await onSend(challenge, message)
            sending = false
            if let failure { error = failure } else { onClose() }
        }
    }
}

// MARK: - Karta v chatu

/// Karta Daily Duelu (výzva i výsledek): výzva, stav obou hráčů, akce povolené serverem.
struct SocialChatDuelCard: View {
    let duel: SocialDuel
    /// Systémová karta s výsledkem (po dohrání).
    var result = false
    var busy = false
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: result ? "trophy.fill" : SocialDuelChallenge.icon(duel.challenge.key))
                    .foregroundStyle(result ? Theme.gold : Theme.brand)
                Text(result ? "VÝSLEDEK DUELU" : "DAILY DUEL")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                SocialDuelStatusPill(duel: duel)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(duel.challenge.title)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(.white)
                if !result {
                    Text(duel.challenge.description)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(spacing: 8) {
                SocialDuelLineRow(line: duel.me, name: "Ty", winner: duel.winner == "me", draw: duel.winner == "draw")
                SocialDuelLineRow(line: duel.them, name: duel.them.player.first.isEmpty ? duel.them.player.displayName : duel.them.player.first,
                                  winner: duel.winner == "them", draw: duel.winner == "draw")
            }
            if let note {
                Text(note)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            actions
        }
        .smartCard(tint: result ? Theme.gold : Theme.brand)
        .accessibilityLabel(accessibility)
    }

    private var note: String? {
        switch duel.status {
        case .open:
            guard let at = SocialBattleFormat.date(duel.expiresAt) else { return nil }
            return "Hraje se do " + SocialBattleFormat.when(at).lowercasedFirst
        case .completed:
            if duel.walkover { return duel.winner == "me" ? "Soupeř nestihl dohrát." : "Nestihl jsi dohrát včas." }
            return nil
        case .declined: return "Duel byl odmítnut."
        case .cancelled: return "Duel byl zrušen."
        case .expired: return "Nikdo nestihl dohrát."
        }
    }

    @ViewBuilder
    private var actions: some View {
        let list = duel.actions.filter { $0 != .unknown }
        if !list.isEmpty {
            VStack(spacing: 8) {
                let primary = list.filter { [.play, .continue, .rematch].contains($0) }
                let secondary = list.filter { [.decline, .cancel, .share].contains($0) }
                if !primary.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(primary, id: \.self) { button($0, prominent: true) }
                    }
                }
                if !secondary.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(secondary, id: \.self) { button($0, prominent: false) }
                    }
                }
            }
        }
    }

    private func button(_ action: SocialDuel.Action, prominent: Bool) -> some View {
        SocialBattleButton(title: title(action), icon: icon(action), prominent: prominent, busy: busy) {
            onAction(.duel(duel, action))
        }
    }

    private func title(_ action: SocialDuel.Action) -> String {
        switch action {
        case .play: "Hrát"
        case .continue: "Pokračovat"
        case .decline: "Odmítnout"
        case .cancel: "Zrušit"
        case .rematch: duel.status == .completed ? "Odveta" : "Vyzvat znovu"
        case .share: "Sdílet"
        case .unknown: ""
        }
    }

    private func icon(_ action: SocialDuel.Action) -> String {
        switch action {
        case .play: "play.fill"
        case .continue: "arrow.right.circle.fill"
        case .decline: "xmark"
        case .cancel: "xmark.circle"
        case .rematch: "arrow.counterclockwise"
        case .share: "square.and.arrow.up"
        case .unknown: "questionmark"
        }
    }

    private var accessibility: String {
        var parts = ["Daily Duel", duel.challenge.title, SocialDuelStatusPill.text(duel)]
        if let mine = duel.me.display { parts.append("ty \(mine)") }
        if let theirs = duel.them.display { parts.append("soupeř \(theirs)") }
        return parts.joined(separator: ", ")
    }
}

/// Jeden hráč duelu: stav (nehraje / hraje / dohrál) a výsledek, je-li vidět.
private struct SocialDuelLineRow: View {
    let line: SocialDuel.Line
    let name: String
    let winner: Bool
    let draw: Bool

    var body: some View {
        HStack(spacing: 10) {
            SocialAvatar(author: line.player, size: 30)
            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if winner {
                Image(systemName: "crown.fill").font(.caption).foregroundStyle(Theme.gold)
            }
            Spacer(minLength: 4)
            Text(value)
                .font(.subheadline.weight(.heavy).monospacedDigit())
                .foregroundStyle(winner ? Theme.brand : (line.display == nil ? .white.opacity(0.45) : .white))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.white.opacity(winner ? 0.1 : 0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var value: String {
        if let display = line.display { return draw ? display + " · remíza" : display }
        switch line.progress {
        case .none: return "Ještě nehrál"
        case .playing: return "Hraje…"
        case .finished: return line.hidden ? "Dohráno 🔒" : "Dohráno"
        }
    }
}

struct SocialDuelStatusPill: View {
    let duel: SocialDuel

    var body: some View {
        Text(Self.text(duel))
            .font(.caption2.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
    }

    static func text(_ duel: SocialDuel) -> String {
        switch duel.status {
        case .open: duel.me.progress == .finished ? "Čeká na soupeře" : "Běží"
        case .completed: duel.winner == "me" ? "Výhra" : duel.winner == "them" ? "Prohra" : "Remíza"
        case .declined: "Odmítnuto"
        case .cancelled: "Zrušeno"
        case .expired: "Vypršelo"
        }
    }

    private var color: Color {
        switch duel.status {
        case .open: Theme.brand
        case .completed: duel.winner == "me" ? Theme.gold : .white.opacity(0.7)
        case .declined, .cancelled, .expired: .white.opacity(0.55)
        }
    }
}

// MARK: - Hra

/// Obrazovka pokusu: zapisuju náhozy, server je ověří a spočítá stav. Pokus je jen jeden a nejde vrátit.
struct SocialDuelPlayView: View {
    let duelId: String
    let api: SocialAPI
    /// Nová podoba duelu (karta v chatu se obnoví hned).
    var onUpdate: (SocialDuelPlay) -> Void
    var onClose: () -> Void

    @State private var play: SocialDuelPlay?
    @State private var visit: [Dart] = []
    @State private var multiplier = 1
    @State private var sending = false
    @State private var error: String?
    @State private var loadFailed = false
    @State private var sentPulse = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var state: SocialDuelState? { play?.attempt?.state }
    private var finished: Bool { play?.attempt?.finished == true }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let play {
                    header(play)
                    if finished {
                        finishedView(play)
                    } else {
                        visitStrip
                        if let error {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.orange)
                                .multilineTextAlignment(.center)
                        }
                        Spacer(minLength: 0)
                        ManualScorePad(multiplier: $multiplier, focus: focus) { dart in
                            guard visit.count < 3, !sending else { return }
                            visit.append(dart)
                            error = nil
                            if visit.count == 3 { submit() }
                        }
                        controls
                    }
                } else if loadFailed {
                    ContentUnavailableView {
                        Label("Duel se nenačetl", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(error ?? "Zkus to znovu.")
                    } actions: {
                        Button("Zkusit znovu") { Task { await load() } }
                    }
                } else {
                    ProgressView().tint(.white).frame(maxHeight: .infinity)
                }
            }
            .padding(16)
            .background(Color(white: 0.04).ignoresSafeArea())
            .navigationTitle(play?.duel.challenge.title ?? "Daily Duel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task { await load() }
        .sensoryFeedback(.impact(weight: .medium), trigger: sentPulse)
        .sensoryFeedback(.success, trigger: finished) { old, new in !old && new }
    }

    private func header(_ play: SocialDuelPlay) -> some View {
        VStack(spacing: 6) {
            Text(play.duel.challenge.description)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                stat(title: "SKÓRE", value: state?.display ?? "–")
                stat(title: "ŠIPKY", value: "\((state?.darts ?? 0) + visit.count)/\(play.duel.challenge.maxDarts)")
                if let target = state?.target, !finished {
                    stat(title: play.duel.challenge.key == "x501" ? "ZBÝVÁ" : "CÍL", value: target, accent: true)
                }
            }
            ProgressView(value: Double(state?.darts ?? 0), total: Double(max(1, play.duel.challenge.maxDarts)))
                .tint(Theme.brand)
                .animation(reduceMotion ? nil : .snappy, value: state?.darts)
        }
    }

    private func stat(title: String, value: String, accent: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 26, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(accent ? Theme.brand : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(title)
                .font(.caption2.weight(.heavy))
                .tracking(1)
                .foregroundStyle(.white.opacity(0.45))
        }
        .accessibilityElement(children: .combine)
    }

    /// Tři pole aktuálního náhozu.
    private var visitStrip: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                let dart = index < visit.count ? visit[index] : nil
                Text(dart.map { SocialDuelDart($0).label } ?? "–")
                    .font(.title3.weight(.heavy).monospacedDigit())
                    .foregroundStyle(dart == nil ? .white.opacity(0.3) : .white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(.white.opacity(dart == nil ? 0.04 : 0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Nához: " + (visit.isEmpty ? "zatím nic" : visit.map { SocialDuelDart($0).label }.joined(separator: ", ")))
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button {
                if !visit.isEmpty { visit.removeLast() }
            } label: {
                Label("Zpět", systemImage: "delete.left").frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .disabled(visit.isEmpty || sending)
            // Kratší nához jen u zavření / přetažení (501) nebo dohození bullu (kolem hodin); jinak ho server odmítne.
            Button(action: submit) {
                HStack {
                    if sending { ProgressView().tint(.black) }
                    Text(visit.count == 3 ? "Zapsat" : "Zapsat (\(visit.count) \(visit.count == 1 ? "šipka" : visit.count == 0 ? "šipek" : "šipky"))")
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.brand)
            .foregroundStyle(.black)
            .disabled(visit.isEmpty || sending || !shortAllowed && visit.count < 3)
        }
    }

    private var shortAllowed: Bool {
        ["x501", "around_clock"].contains(play?.duel.challenge.key ?? "")
    }

    /// Zvýrazněné pole na klávesnici podle cíle (T20, double, kolem hodin).
    private var focus: Int? {
        guard let key = play?.duel.challenge.key else { return nil }
        switch key {
        case "t20": return 20
        case "bull": return 25
        case "around_clock", "bobs27", "doubles":
            guard let target = state?.target else { return nil }
            if target == "Bull" { return 25 }
            return Int(target.replacingOccurrences(of: "D", with: ""))
        default: return nil
        }
    }

    private func finishedView(_ play: SocialDuelPlay) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: play.duel.winner == "me" ? "trophy.fill" : "checkmark.seal.fill")
                .font(.system(size: 56, weight: .bold))
                .foregroundStyle(play.duel.winner == "me" ? Theme.gold : Theme.brand)
                .symbolEffect(.bounce, value: finished)
            Text(state?.display ?? "")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Text(resultText(play.duel))
                .font(.body.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            Spacer()
            Button("Zpět do chatu", action: onClose)
                .buttonStyle(.borderedProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
        }
    }

    private func resultText(_ duel: SocialDuel) -> String {
        switch duel.status {
        case .completed:
            let them = duel.them.display.map { "Soupeř: \($0)." } ?? ""
            switch duel.winner {
            case "me": return "Vyhrál jsi! \(them)"
            case "them": return "Tentokrát prohra. \(them)"
            default: return "Remíza. \(them)"
            }
        default:
            return "Dohráno. Výsledek soupeře uvidíš, až dohraje i on."
        }
    }

    private func load() async {
        loadFailed = false
        error = nil
        do {
            var current = try await api.duel(duelId)
            if current.attempt == nil, current.duel.actions.contains(.play) {
                current = try await api.duel(duelId, action: .play)
                onUpdate(current)
            }
            play = current
        } catch {
            self.error = Self.message(error)
            loadFailed = true
        }
    }

    private func submit() {
        guard let attempt = play?.attempt, !visit.isEmpty, !sending else { return }
        let darts = visit.map(SocialDuelDart.init)
        let index = attempt.visits.count
        sending = true
        Task {
            defer { sending = false }
            do {
                let next = try await api.duelVisit(duelId, index: index, darts: darts)
                withAnimation(reduceMotion ? nil : .snappy) {
                    play = next
                    visit = []
                }
                sentPulse += 1
                onUpdate(next)
            } catch {
                // Nához zůstane, jde opravit (Zpět) a odeslat znovu.
                self.error = Self.message(error)
            }
        }
    }

    static func message(_ error: Error) -> String {
        (error as? SocialHTTPError).map { $0.message.isEmpty ? "Akce se nepovedla." : $0.message } ?? error.localizedDescription
    }
}

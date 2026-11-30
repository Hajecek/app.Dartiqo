import SwiftUI

/// Kariérní zápas šipku po šipce. Uživatel zadává šipky na dotykovém terči Dartiqo,
/// pravidla X01 i soupeře (AI) počítá server; každá šipka se hned uloží.
struct CareerMatchView: View {
    let careerID: String
    let matchID: Int
    var onClose: () -> Void

    @State private var match: CareerMatch?
    @State private var sending = false
    @State private var error: String?
    @State private var confirmSimulate = false
    @State private var lastAIDarts: [CareerMatch.Thrown] = []
    /// Šipky čekající na odeslání: rychlé klepání se neztratí, server je dostane v pořadí.
    @State private var queue: [Dart] = []

    var body: some View {
        NavigationStack {
            Group {
                if let match {
                    if match.finished { result(match) } else { board(match) }
                } else if let error {
                    ContentUnavailableView("Zápas se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                } else {
                    ProgressView()
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(match?.round ?? "Zápas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít") { onClose() }
                }
                if match?.finished == false {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button("Dosimulovat zápas") { confirmSimulate = true }
                        } label: { Image(systemName: "ellipsis.circle") }
                    }
                }
            }
            .confirmationDialog("Dosimulovat zbytek zápasu od aktuálního skóre?", isPresented: $confirmSimulate, titleVisibility: .visible) {
                Button("Dosimulovat") { Task { await simulate() } }
                Button("Hrát dál", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
        .task { await load() }
    }

    // MARK: Hra

    private func board(_ m: CareerMatch) -> some View {
        VStack(spacing: 12) {
            if let tournament = m.tournament {
                Text(tournament).font(.footnote).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                ForEach(Array(m.players.enumerated()), id: \.offset) { index, p in
                    playerPanel(p, active: m.activeSlot == index, isUser: m.userSlot == index, sets: m.setsToWin > 1)
                }
            }
            .padding(.horizontal, 16)
            visitRow(m)
            TouchDartboard(marks: [], interactive: canThrow(m), suggestion: suggestion(m)) { dart in
                enqueue(dart)
            }
            .padding(.horizontal, 8)
            .opacity(m.isUserTurn ? 1 : 0.5)
            HStack {
                Button {
                    enqueue(Dart(0, 1))
                } label: { Label("Mimo", systemImage: "xmark.circle") }
                    .buttonStyle(.bordered)
                    .disabled(!canThrow(m))
                Spacer()
                Button {
                    Task { await undo() }
                } label: { Label("Zpět", systemImage: "arrow.uturn.backward") }
                    .buttonStyle(.bordered)
                    .disabled(!m.isUserTurn || sending || !queue.isEmpty || m.visit.isEmpty)
            }
            .padding(.horizontal, 16)
            if let error {
                Text(error).font(.footnote).foregroundStyle(.red).padding(.horizontal, 16)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 8)
    }

    private func playerPanel(_ p: CareerMatch.Player, active: Bool, isUser: Bool, sets: Bool) -> some View {
        VStack(spacing: 4) {
            Text(isUser ? "Ty" : p.name).font(.footnote.weight(.semibold)).lineLimit(1)
            Text("\(p.remaining)").font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit()
            Text(sets ? "Sety \(p.sets) · Legy \(p.legs)" : "Legy \(p.legs)").font(.caption).foregroundStyle(.secondary)
            Text(p.average.map { String(format: "Ø %.1f", $0) } ?? "Ø –").font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(active ? Theme.accentFill.opacity(0.18) : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(active ? Theme.accentFill : .clear, lineWidth: 2))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(isUser ? "Ty" : p.name), zbývá \(p.remaining), legy \(p.legs)\(active ? ", na tahu" : "")")
    }

    private func visitRow(_ m: CareerMatch) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    let thrown = m.visit.map { Dart($0.segment, $0.multiplier) } + queue
                    let dart = i < thrown.count ? thrown[i] : nil
                    Text(dart?.label ?? "–")
                        .font(.headline.monospacedDigit())
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            Group {
            if m.isUserTurn, let hint = m.checkoutHint, !hint.isEmpty {
                Text("Checkout: " + hint.joined(separator: " · ")).font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
            } else if !m.isUserTurn {
                Text("Hází soupeř…").font(.caption).foregroundStyle(.secondary)
            } else if !lastAIDarts.isEmpty {
                Text("Soupeř: " + lastAIDarts.map { Dart($0.segment, $0.multiplier).label }.joined(separator: " ") + " = \(lastAIDarts.map(\.score).reduce(0, +))")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text(" ").font(.caption)
            }
            }
            .frame(height: 18)
        }
        .padding(.horizontal, 16)
    }

    private func canThrow(_ m: CareerMatch) -> Bool {
        m.isUserTurn && m.visit.count + queue.count < 3
    }

    private func enqueue(_ dart: Dart) {
        guard let m = match, canThrow(m) else { return }
        queue.append(dart)
        if !sending { Task { await drain() } }
    }

    /// Odesílá šipky z fronty jednu po druhé (server hlídá pořadí přes seq).
    private func drain() async {
        while !queue.isEmpty {
            let dart = queue[0]
            let ok = await throwDart(dart)
            queue.removeFirst()
            if !ok { queue.removeAll() }
        }
    }

    private func suggestion(_ m: CareerMatch) -> Dart? {
        guard m.isUserTurn, let first = m.checkoutHint?.first else { return nil }
        if first == "BULL" { return Dart(25, 2) }
        if first == "25" { return Dart(25, 1) }
        let mult = ["S": 1, "D": 2, "T": 3][String(first.prefix(1))] ?? 1
        return Int(first.dropFirst()).map { Dart($0, mult) }
    }

    // MARK: Výsledek

    private func result(_ m: CareerMatch) -> some View {
        VStack(spacing: 18) {
            Spacer()
            let userID = m.userSlot.map { m.players[$0].id }
            let won = m.winnerId != nil && m.winnerId == userID
            Image(systemName: won ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 56)).foregroundStyle(won ? Theme.accentFill : .secondary)
            Text(won ? "Výhra!" : "Prohra").font(.largeTitle.weight(.bold))
            if let r = m.result {
                // Z pohledu hráče: ty vždy vlevo / nahoře
                let me = r.p1.id == userID ? r.p1 : r.p2
                let them = r.p1.id == userID ? r.p2 : r.p1
                Text(m.setsToWin > 1 ? "\(me.sets) : \(them.sets) v setech" : "\(me.legs) : \(them.legs)")
                    .font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                VStack(spacing: 8) {
                    resultLine(me)
                    resultLine(them)
                }
                .padding(16)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
            }
            Spacer()
            Button {
                onClose()
            } label: {
                Text("Zpět do kariéry").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent).tint(Theme.accentFill).foregroundStyle(Theme.onAccent)
        }
        .padding(24)
    }

    private func resultLine(_ s: CareerMatch.Side) -> some View {
        HStack {
            Text(s.name).lineLimit(1)
            Spacer()
            Text(s.average.map { String(format: "Ø %.1f", $0) } ?? "–").monospacedDigit()
            Text("180: \(s.s180 ?? 0)").foregroundStyle(.secondary)
            Text("HC \(s.highCheckout.map(String.init) ?? "–")").foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    // MARK: Akce

    private func load() async {
        guard let api = CareerAPI() else { error = "Přihlas se ke svému účtu Dartiqo."; return }
        do { match = try await api.match(careerID, match: matchID) } catch { self.error = error.localizedDescription }
    }

    @discardableResult
    private func throwDart(_ dart: Dart) async -> Bool {
        guard let api = CareerAPI(), let current = match, current.isUserTurn else { return false }
        sending = true
        defer { sending = false }
        let before = current.nextSeq
        do {
            let next = try await api.dart(careerID, match: matchID, seq: before, dartId: UUID(), segment: dart.segment, multiplier: dart.multiplier)
            // Šipky soupeře, které server mezitím hodil
            lastAIDarts = next.darts.filter { $0.seq > before && $0.ai }.suffix(3).map { $0 }
            match = next
            error = nil
            return true
        } catch let e as CareerAPIError where e.code == "dart_sequence" || e.code == "not_your_turn" {
            error = e.message
            await load()
        } catch {
            self.error = error.localizedDescription
        }
        return false
    }

    private func undo() async {
        guard let api = CareerAPI(), !sending else { return }
        sending = true
        defer { sending = false }
        do { match = try await api.undo(careerID, match: matchID) } catch { self.error = error.localizedDescription }
    }

    private func simulate() async {
        guard let api = CareerAPI() else { return }
        do {
            let state = try await api.state(careerID)
            if let decision = state.pendingDecision {
                _ = try await api.decide(careerID, event: decision.eventId, choice: "simulate", version: state.career.stateVersion)
            }
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

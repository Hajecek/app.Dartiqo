import Foundation

extension Match {
    /// Applies a real visit. Unthrown darts after a bust or finish are discarded.
    public mutating func submit(_ darts: [Dart], allowPartial: Bool = false) throws {
        guard currentDarts.isEmpty else { throw GameError.unfinishedVisit }
        var next = self
        try next.applyVisit(darts)
        if !allowPartial && darts.count < 3 && next.visits.last?.bust != true && next.visits.last?.checkout != true { throw GameError.invalidDarts }
        self = next
    }
    private mutating func applyVisit(_ darts: [Dart]) throws {
        guard !finished else { throw GameError.finished }
        guard legWinner == nil, !needsBullOff, !needsDecidingStarter else { throw GameError.legEnded }
        guard (1...3).contains(darts.count), darts.allSatisfy(\.isValid) else { throw GameError.invalidDarts }
        undoStack.append(snapshot)
        let index = active
        let before = states[index]
        var used: [Dart] = []; var credited = 0; var bust = false; var won = false
        for dart in darts {
            used.append(dart)
            switch config.mode {
            case .x01:
                let rule = config.outRule(for: index)
                let doubleIn = config.doubleIn(for: index)
                if !ScoringRules.counts(dart, opened: states[index].opened, doubleIn: doubleIn) { continue }
                if doubleIn && !states[index].opened { states[index].opened = true }
                if ScoringRules.isBust(remaining: states[index].remaining, dart: dart, rule: rule) {
                    states[index] = before; credited = 0; bust = true
                } else {
                    states[index].remaining -= dart.score; credited += dart.score; won = states[index].remaining == 0
                }
            case .cricket:
                let numbers = config.settings.activeCricketNumbers
                guard numbers.contains(dart.segment) else { continue }
                let old = states[index].marks[dart.segment, default: 0]
                let excess = max(0, old + dart.multiplier - 3)
                states[index].marks[dart.segment] = min(3, old + dart.multiplier)
                if !config.settings.cricketNoScore && states.indices.contains(where: { $0 != index && states[$0].marks[dart.segment, default: 0] < 3 }) {
                    states[index].points += excess * dart.segment; credited += excess * dart.segment
                }
                won = numbers.allSatisfy { states[index].marks[$0, default: 0] == 3 } && (config.settings.cricketNoScore || states.indices.allSatisfy { $0 == index || states[index].points >= states[$0].points })
            case .aroundClock:
                let target = states[index].clockTarget == 21 ? 25 : states[index].clockTarget
                if dart.segment == target && (target == 25 ? (config.settings.clockStyle == .any || dart.multiplier == 2) : config.settings.clockStyle.accepts(dart)) { states[index].clockTarget += 1; credited += 1 }
                won = states[index].clockTarget == 22
            case .countUp:
                states[index].points += dart.score; credited += dart.score
            }
            if bust || won { break }
        }
        states[index].rounds += 1
        visits.append(Visit(player: index, leg: leg, darts: used, credited: credited, bust: bust, checkout: won, remaining: states[index].remaining))
        if isGhost(index) { ghostVisitIndex = (ghostVisitIndex ?? 0) + 1 }
        if config.mode == .countUp && states.allSatisfy({ $0.rounds >= config.settings.countUpRounds }) {
            let high = states.map(\.points).max() ?? 0
            let leaders = states.indices.filter { states[$0].points == high }
            winner = leaders.count == 1 ? leaders[0] : nil
            finished = true; completedAt = Date()
        } else if won {
            winLeg(index)
        } else {
            active = (active + 1) % players.count
            checkDartLimit()
        }
    }
    private mutating func winLeg(_ index: Int) {
        states[index].legs += 1; legWinner = index
        let instant = [.aroundClock, .countUp].contains(config.mode)
        if instant || config.setsToWin <= 1 {
            if instant || states[index].legs >= config.legsToWin {
                finished = true; winner = index; completedAt = Date()
            }
        } else if states[index].legs >= config.legsToWin {
            states[index].sets += 1
            if states[index].sets >= config.setsToWin {
                finished = true; winner = index; completedAt = Date()
            }
        }
    }
    /// Kolik šipek na hráče v legu zbývá do rozhozu. `nil`, když se limit nehraje.
    public var dartLimitRounds: Int? {
        guard config.mode == .x01, let limit = config.settings.dartLimit, limit >= 3 else { return nil }
        return limit / 3
    }
    /// Po posledním kole limitu se leg nedohrává. Rozhodne rozhoz na střed.
    mutating func checkDartLimit() {
        guard let rounds = dartLimitRounds, legWinner == nil, !finished,
              continuedPastLimitLegs?.contains(leg) != true,
              states.allSatisfy({ $0.rounds >= rounds }) else { return }
        awaitingBullOff = true
    }
    /// Zruší rozhoz a dovolí aktuální leg dohrát. V dalších legech limit znovu platí.
    public mutating func continuePastDartLimit() {
        guard needsBullOff else { return }
        undoStack.append(snapshot)
        awaitingBullOff = nil
        var continued = continuedPastLimitLegs ?? []
        continued.insert(leg)
        continuedPastLimitLegs = continued
    }
    /// Leg po vypršení limitu bere vítěz rozhozu na střed.
    public mutating func awardBullOff(to player: Int) {
        guard needsBullOff, players.indices.contains(player) else { return }
        undoStack.append(snapshot)
        pendingDarts = nil
        awaitingBullOff = nil
        var decided = bullOffLegs ?? [:]
        decided[leg] = player
        bullOffLegs = decided
        winLeg(player)
    }
    public mutating func nextLeg() {
        guard legWinner != nil, !finished else { return }
        // Keep last visit snapshot so undo at the start of a leg restores its winning visit.
        let setClosed = config.setsToWin > 1 && states.contains { $0.legs >= config.legsToWin }
        states = states.enumerated().map { player, state in
            var fresh = PlayerState(config: config, player: player)
            fresh.sets = state.sets
            fresh.legs = setClosed ? 0 : state.legs
            return fresh
        }
        starter = (starter + 1) % players.count; active = starter; leg += 1; legWinner = nil
        if openingStarter == nil { openingStarter = resolvedOpeningStarter }
        awaitingDecidingStarter = Self.isDecidingLegScore(states: states, legsToWin: config.legsToWin, players: players.count) ? true : nil
    }
    /// Stav, kdy další leg rozhoduje set nebo zápas (např. 3:3 při first-to-4).
    public static func isDecidingLegScore(states: [PlayerState], legsToWin: Int, players: Int) -> Bool {
        guard players > 1, legsToWin > 1 else { return false }
        return states.filter { $0.legs >= legsToWin - 1 }.count >= 2
    }
    /// Potvrdí, kdo začíná rozhodující leg.
    public mutating func resolveDecidingStarter(to player: Int) {
        guard needsDecidingStarter, players.indices.contains(player) else { return }
        starter = player
        active = player
        awaitingDecidingStarter = nil
    }
    /// Pro simulace a testy — ve hře start rozhodujícího legu volí hráč.
    public mutating func autoResolveDecidingStarterIfNeeded() {
        guard needsDecidingStarter else { return }
        resolveDecidingStarter(to: resolvedOpeningStarter)
    }
    public mutating func undo() {
        guard let old = undoStack.popLast() else { return }
        pendingDarts = nil
        states = old.states; active = old.active; starter = old.starter; leg = old.leg
        legWinner = old.legWinner; winner = old.winner; finished = old.finished
        awaitingBullOff = old.awaitingBullOff; bullOffLegs = old.bullOffLegs
        continuedPastLimitLegs = old.continuedPastLimitLegs
        awaitingDecidingStarter = old.awaitingDecidingStarter
        ghostVisitIndex = old.ghostVisitIndex
        visits = Array(visits.prefix(old.visitCount)); completedAt = nil
    }
    /// Vrátí zápas do stavu těsně před zvoleným kolem; to i všechna další kola zmizí.
    @discardableResult
    public mutating func rewind(before visitID: UUID) -> Bool {
        guard let index = visits.firstIndex(where: { $0.id == visitID }) else { return false }
        var next = self
        next.pendingDarts = nil
        while next.visits.count > index, !next.undoStack.isEmpty { next.undo() }
        guard next.visits.count == index else { return false }
        self = next
        return true
    }
    /// Undo bot/ghost replies together with the human visit they answered.
    public mutating func undoHumanTurn() {
        guard !undoStack.isEmpty else { return }
        let hasHuman = players.indices.contains { players[$0].botLevel == nil && !isGhost($0) }
        repeat { undo() } while hasHuman && (currentPlayer.botLevel != nil || isGhostTurn) && !undoStack.isEmpty
    }

}

public enum Checkout {
    /// Doubles players actually aim at when finishing (most common first).
    private static let preferredDoubles = [20, 16, 8, 4, 2, 18, 12, 10, 6, 14, 5, 9, 11, 13, 15, 17, 19, 7, 3, 1, 25]

    /// Setup shots in human preference: big trebles → bull → singles → rare trebles last.
    /// Avoids tips like T3 for 15; prefers S7→D4 / S3→D6 style routes.
    private static let preferredSetups: [Dart] = {
        let power = [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10].map { Dart($0, 3) }
        let bull = [Dart(25, 2), Dart(25)]
        let singles = (1...20).reversed().map { Dart($0) }
        let rareTrebles = [9, 8, 7, 6, 5, 4, 3, 2, 1].map { Dart($0, 3) }
        let setupDoubles = [20, 16, 8, 4, 2, 18, 12, 10, 6, 14].map { Dart($0, 2) }
        return power + bull + singles + rareTrebles + setupDoubles
    }()

    /// První nahrávka pro daný součet. Stejné pořadí jako `preferredSetups`, jen bez lineárního hledání.
    private static let setupByScore: [Int: Dart] = {
        var map: [Int: Dart] = [:]
        for dart in preferredSetups where map[dart.score] == nil {
            map[dart.score] = dart
        }
        return map
    }()

    /// Nahrávka, na kterou se běžně míří. Treble pod desítkou a střed zůstávají jako nouzovka:
    /// 61 je T15 D8, ne T7 D20, a 90 je T18 D18, ne bull D20.
    private static let naturalSetupByScore: [Int: Dart] = {
        var map: [Int: Dart] = [:]
        for dart in preferredSetups where map[dart.score] == nil {
            if dart.multiplier == 3, dart.segment < 10 { continue }
            if dart == Dart(25, 2) { continue }
            map[dart.score] = dart
        }
        return map
    }()

    /// Dopočítá zavření a sehrávky mimo klepnutí. Číselník pak jen sáhne do hotové tabulky.
    public static func prepare() {
        AdviceCache.shared.warmIfNeeded()
    }

    /// Legal checkout using routes players recognise — popular doubles and natural setups.
    /// U tří šipek preferuje první ránu, po které single (špatný zásah do stejného pole) stále nechá zavření.
    /// Např. 123 jde přes T19 (S19 → 104), ne T20 (S20 → 103, dvěma šipkami nejde).
    public static func route(for score: Int, rule: OutRule = .double, darts: Int = 3) -> [Dart]? {
        guard score > 0, darts > 0, score <= 180 else { return nil }
        let key = CacheKey(score: score, rule: rule, darts: darts)
        if let stored = AdviceCache.shared.route(for: key) { return stored.path }
        let value = computeRoute(score: score, rule: rule, darts: darts)
        AdviceCache.shared.storeRoute(value, for: key)
        return value
    }

    private static func computeRoute(score: Int, rule: OutRule, darts: Int) -> [Dart]? {
        let ends = finishingDarts(rule: rule)

        for end in ends where end.score == score { return [end] }
        if darts >= 2, let two = twoDart(score: score, ends: ends) { return two }
        if darts >= 3 {
            // 135: střed. 50 nechá 85, 25 nechá 110 (T20, bull). S20 by nechalo 115 a dvě šipky nestačí.
            if score == 135, rule == .double,
               let rest = twoDart(score: 85, ends: ends) {
                return [Dart(25, 2)] + rest
            }
            var fallback: [Dart]?
            for first in preferredSetups {
                let left = score - first.score
                guard left > 0 else { continue }
                let path: [Dart]
                if let end = ends.first(where: { $0.score == left }) {
                    path = [first, end]
                } else if let rest = twoDart(score: left, ends: ends) {
                    path = [first] + rest
                } else {
                    continue
                }
                if fallback == nil { fallback = path }
                // Bull nepoužívat jako „bezpečnější“ náhradu za T20 — jen číselná pole.
                if first.segment <= 20, singleMissStillFinishable(first, from: score, rule: rule, dartsLeft: darts - 1) {
                    return path
                }
            }
            return fallback
        }
        return nil
    }

    /// `true`, když zásah do single stejného segmentu (u bull do 25) pořád nechá finish ve zbývajících šipkách.
    static func singleMissStillFinishable(_ dart: Dart, from score: Int, rule: OutRule, dartsLeft: Int) -> Bool {
        guard dartsLeft > 0, dart.multiplier >= 2 else { return true }
        let floor = rule == .straight ? 1 : 2
        let leave: Int
        if dart.segment == 25 {
            leave = score - 25
        } else if (1...20).contains(dart.segment) {
            leave = score - dart.segment
        } else {
            return true
        }
        if leave == 0 { return rule == .straight }
        guard leave >= floor else { return false }
        return canFinish(leave, rule: rule, darts: dartsLeft)
    }

    private static func finishingDarts(rule: OutRule) -> [Dart] {
        let doubles = preferredDoubles.map { Dart($0, 2) }
        switch rule {
        case .double:
            return doubles
        case .master:
            let trebles = (1...20).reversed().map { Dart($0, 3) }
            return doubles + trebles
        case .straight:
            return doubles + preferredSetups
        }
    }

    /// Trojky, na které se normálně míří. Nižší trojky (T9 a dolů) zůstávají až jako nouzovka.
    private static let normalTrebleSegments = [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10]
    /// Doubly, které po trojce dávají smysl. Bez D6 a D2: 72 je T16–D12, 68 je T20–D4, ne dvě dvojky.
    private static let favouriteFinishSegments: Set<Int> = [20, 16, 8, 12, 10, 4, 18]

    /// Prefer leaving a popular double; pick the most natural setup that scores the remainder.
    /// Když by první šipka byla taky double (72 → D16 D20), vezme se trojka na normální číslo (T16 D12).
    private static func twoDart(score: Int, ends: [Dart]) -> [Dart]? {
        let straight = paired(score: score, ends: ends)
        if let straight, isSetupDouble(straight[0]),
           let normal = trebleOntoFavouriteDouble(score: score, ends: ends) {
            return normal
        }
        return straight
    }

    /// Nejdřív běžná nahrávka na kterýkoli double. Až když žádná není, vezme se i malý treble nebo střed.
    private static func paired(score: Int, ends: [Dart]) -> [Dart]? {
        for setups in [naturalSetupByScore, setupByScore] {
            for end in ends {
                let need = score - end.score
                guard need > 0, let setup = setups[need] else { continue }
                return [setup, end]
            }
        }
        return nil
    }

    private static func isSetupDouble(_ dart: Dart) -> Bool {
        dart.multiplier == 2 && dart.segment <= 20
    }

    /// Nejvyšší běžná trojka, po které zbývá double, na který se opravdu míří.
    private static func trebleOntoFavouriteDouble(score: Int, ends: [Dart]) -> [Dart]? {
        for segment in normalTrebleSegments {
            let treble = Dart(segment, 3)
            let left = score - treble.score
            guard left > 0 else { continue }
            guard let end = ends.first(where: {
                $0.score == left && $0.multiplier == 2 && favouriteFinishSegments.contains($0.segment)
            }) else { continue }
            return [treble, end]
        }
        return nil
    }

    /// `nil`, když skóre v daném počtu šipek a pravidle out nejde zavřít.
    public static func canFinish(_ score: Int, rule: OutRule = .double, darts: Int = 3) -> Bool {
        route(for: score, rule: rule, darts: darts) != nil
    }

    /// Další rozumné cesty vedle té preferované. Prázdné pole znamená nezavřitelné skóre.
    public static func alternatives(for score: Int, rule: OutRule = .double, darts: Int = 3, limit: Int = 3) -> [[Dart]] {
        guard limit > 0, canFinish(score, rule: rule, darts: darts) else { return [] }
        var found: [[Dart]] = []
        func add(_ path: [Dart]) {
            guard found.count < limit, path.reduce(0, { $0 + $1.score }) == score, !found.contains(path) else { return }
            found.append(path)
        }
        if let preferred = route(for: score, rule: rule, darts: darts) { add(preferred) }
        let ends = finishingDarts(rule: rule)
        if darts >= 1 {
            for end in ends where end.score == score { add([end]) }
        }
        if darts >= 2 {
            for end in ends {
                let need = score - end.score
                guard need > 0 else { continue }
                for setup in preferredSetups where setup.score == need { add([setup, end]) }
            }
        }
        if darts >= 3, found.count < limit {
            for end in ends where found.count < limit {
                let rest = score - end.score
                guard rest > end.score else { continue }
                for first in preferredSetups.prefix(24) where found.count < limit && first.score < rest {
                    let midNeed = rest - first.score
                    guard midNeed > 0, let second = preferredSetups.first(where: { $0.score == midNeed }) else { continue }
                    add([first, second, end])
                }
            }
        }
        return found
    }

    /// One-dart leaves players recognise, best first. Bull sits with the big doubles.
    private static let favouriteLeaves = [40, 32, 50, 36, 24, 16, 20, 8, 12, 28, 18, 38, 34, 30, 26, 22, 14, 10, 6, 4, 2]
    /// Comfortable two- and three-dart scores when a double is out of reach this visit.
    private static let classicLeaves = [100, 80, 60, 110, 120, 81, 85, 90, 96, 64, 68, 76, 84, 41, 45, 61, 65, 70, 130, 140, 150]

    /// Natural scoring shots for a setup: big trebles, singles, bull, then rarer beds.
    private static let setupAims: [Dart] = {
        var seen = Set<Dart>()
        var aims: [Dart] = []
        func add(_ dart: Dart) {
            guard seen.insert(dart).inserted else { return }
            aims.append(dart)
        }
        for segment in [20, 19, 18, 17, 16, 15] { add(Dart(segment, 3)) }
        for segment in stride(from: 20, through: 1, by: -1) { add(Dart(segment)) }
        add(Dart(25, 2)); add(Dart(25))
        for segment in stride(from: 14, through: 1, by: -1) { add(Dart(segment, 3)) }
        for segment in [20, 16, 8, 4, 2, 18, 12, 10, 6, 14] { add(Dart(segment, 2)) }
        for segment in 1...20 { add(Dart(segment, 2)) }
        return aims
    }()

    /// První přirozená rána pro daný součet. Pořadí je stejné jako u `setupAims`.
    private static let aimByScore: [Int: Dart] = {
        var map: [Int: Dart] = [:]
        for dart in setupAims where map[dart.score] == nil {
            map[dart.score] = dart
        }
        return map
    }()

    private static let checkoutableLeaves: [OutRule: [Int]] = {
        Dictionary(uniqueKeysWithValues: OutRule.allCases.map { rule in
            (rule, (1...170).filter { route(for: $0, rule: rule, darts: 3) != nil })
        })
    }()

    /// A visit that cannot finish. `darts` land on `leaves`, which itself has a checkout.
    public struct SetupHint: Equatable {
        public let darts: [Dart]
        public let leaves: Int
        public let leaveLabel: String
    }

    /// When a finish is impossible, the most natural way to leave a score you can close later.
    public static func setup(for score: Int, rule: OutRule = .double, darts: Int = 3) -> SetupHint? {
        guard (1...3).contains(darts), (2...180).contains(score) else { return nil }
        let key = CacheKey(score: score, rule: rule, darts: darts)
        if let stored = AdviceCache.shared.setup(for: key) { return stored.hint }
        let value = computeSetup(score: score, rule: rule, darts: darts)
        AdviceCache.shared.storeSetup(value, for: key)
        return value
    }

    private static func computeSetup(score: Int, rule: OutRule, darts: Int) -> SetupHint? {
        guard route(for: score, rule: rule, darts: darts) == nil else { return nil }
        let floor = rule == .straight ? 1 : 2
        guard score > floor else { return nil }

        var best: (path: [Dart], leave: Int, quality: Int)?
        for leave in checkoutableLeaves[rule] ?? [] where leave >= floor && leave < score {
            guard let path = scoringPath(need: score - leave, darts: darts), !path.isEmpty else { continue }
            let quality = setupQuality(path: path, leave: leave, from: score, rule: rule, floor: floor)
            if best == nil || quality < best!.quality {
                best = (path, leave, quality)
            }
        }
        guard let best else { return nil }
        return SetupHint(darts: best.path, leaves: best.leave, leaveLabel: leaveLabel(for: best.leave, rule: rule))
    }

    private static func leaveLabel(for leave: Int, rule: OutRule) -> String {
        if let dart = route(for: leave, rule: rule, darts: 1)?.first {
            if dart.segment == 25, dart.multiplier == 2 { return "Bull" }
            return dart.label
        }
        return "\(leave)"
    }

    private static func setupQuality(path: [Dart], leave: Int, from score: Int, rule: OutRule, floor: Int) -> Int {
        var quality: Int
        if let rank = favouriteLeaves.firstIndex(of: leave) {
            quality = rank * 55
        } else if let rank = classicLeaves.firstIndex(of: leave) {
            quality = 640 + rank * 18
        } else if let finish = route(for: leave, rule: rule, darts: 3) {
            quality = 980 + finish.count * 120
            if let end = finish.last, end.multiplier == 2 || end.segment == 25 {
                quality += (preferredDoubles.firstIndex(of: end.segment) ?? 24) * 8
            }
        } else {
            quality = 5_000
        }
        if leave <= 4 { quality += 500 }
        for (index, dart) in path.enumerated() {
            let aim = setupAims.firstIndex(of: dart) ?? 100
            quality += aim * (index == 0 ? 14 : 4)
        }
        quality += (path.count - 1) * 35
        if let first = path.first {
            quality -= insurance(first, from: score, floor: floor, rule: rule)
        }
        return quality
    }

    /// Treble (and double) beds where a smaller ring still leaves a finish.
    private static func insurance(_ dart: Dart, from score: Int, floor: Int, rule: OutRule) -> Int {
        guard dart.segment <= 20 else { return 0 }
        var bonus = 0
        if dart.multiplier >= 2 {
            let single = score - dart.segment
            if single >= floor, route(for: single, rule: rule, darts: 3) != nil { bonus += 220 }
        }
        if dart.multiplier == 3 {
            let double = score - dart.segment * 2
            if double >= floor, route(for: double, rule: rule, darts: 3) != nil { bonus += 80 }
        }
        return bonus
    }

    /// Fewest, most natural darts that score exactly `need`.
    private static func scoringPath(need: Int, darts: Int) -> [Dart]? {
        if need == 0 { return [] }
        let key = (need << 2) | darts
        if let stored = AdviceCache.shared.path(for: key) { return stored.path }
        let path = findScoringPath(need: need, darts: darts)
        AdviceCache.shared.storePath(path, for: key)
        return path
    }

    private static func findScoringPath(need: Int, darts: Int) -> [Dart]? {
        guard darts > 0, need > 0, need <= 60 * darts else { return nil }
        if let single = aimByScore[need] { return [single] }
        guard darts > 1 else { return nil }
        for first in setupAims where first.score < need {
            if let rest = scoringPath(need: need - first.score, darts: darts - 1) {
                return [first] + rest
            }
        }
        return nil
    }

    private struct CacheKey: Hashable {
        var score: Int
        var rule: OutRule
        var darts: Int
    }

    private struct RouteBox { var path: [Dart]? }
    private struct SetupBox { var hint: SetupHint? }
    private struct PathBox { var path: [Dart]? }

    /// Hotové cesty. Hledání běží jednou, další klepnutí na číselník už jen čte.
    private final class AdviceCache {
        static let shared = AdviceCache()
        private let lock = NSLock()
        private var routes: [CacheKey: RouteBox] = [:]
        private var setups: [CacheKey: SetupBox] = [:]
        private var paths: [Int: PathBox] = [:]
        private var started = false

        func route(for key: CacheKey) -> RouteBox? {
            lock.lock()
            defer { lock.unlock() }
            return routes[key]
        }

        func storeRoute(_ path: [Dart]?, for key: CacheKey) {
            lock.lock()
            routes[key] = RouteBox(path: path)
            lock.unlock()
        }

        func setup(for key: CacheKey) -> SetupBox? {
            lock.lock()
            defer { lock.unlock() }
            return setups[key]
        }

        func storeSetup(_ hint: SetupHint?, for key: CacheKey) {
            lock.lock()
            setups[key] = SetupBox(hint: hint)
            lock.unlock()
        }

        func path(for key: Int) -> PathBox? {
            lock.lock()
            defer { lock.unlock() }
            return paths[key]
        }

        func storePath(_ path: [Dart]?, for key: Int) {
            lock.lock()
            paths[key] = PathBox(path: path)
            lock.unlock()
        }

        func warmIfNeeded() {
            lock.lock()
            if started {
                lock.unlock()
                return
            }
            started = true
            lock.unlock()
            DispatchQueue.global(qos: .userInitiated).async {
                for rule in OutRule.allCases {
                    for darts in 1...3 {
                        for score in 1...180 {
                            _ = Checkout.route(for: score, rule: rule, darts: darts)
                        }
                    }
                }
                for rule in OutRule.allCases {
                    for darts in 1...3 {
                        for score in 2...180 {
                            _ = Checkout.setup(for: score, rule: rule, darts: darts)
                        }
                    }
                }
            }
        }
    }
}

import Foundation
import simd

/// Sledování terče z poslední známé mapy. Stejný princip, jakým aplikace s kamerou (DeepDarts, Autodarts, GRAN)
/// drží mapu i po posunu kamery: terč se nehledá pokaždé od nuly, ale stávající mapa se dorovná na to,
/// co kamera vidí teď.
///
/// Z mapy ví, kde mají být okraje doublu a triplu. Na paprscích kolem dokola najde skutečné okraje barevných
/// prstenců (to dá střed, velikost a perspektivu) a na prstencích skutečné přechody červená/zelená
/// u drátů segmentů (to dá natočení). Čísla polí zůstávají podle předchozí mapy, takže se 20 nikdy nepřehodí.
/// Snese šipky v terči, odlesk i chybějící kus prstence: body, které nesedí, vyřadí.
nonisolated enum BoardRefiner {
    /// Okraje barevných prstenců na desce (vnější double = 1).
    static let tripleEdges = (inner: 0.58235, outer: 0.62941)
    static let doubleEdges = (inner: 0.95294, outer: 1.0)
    static let tripleMid = (0.58235 + 0.62941) / 2
    static let doubleMid = (0.95294 + 1.0) / 2

    /// Paprsků po obvodu pro okraje prstenců.
    static let rayCount = 240
    /// Kroků po obvodu pro přechody barev (0,25°).
    static let arcSteps = 1440
    /// Jak daleko od mapy se okraj prstence ještě hledá (v poloměrech terče).
    static let radialReach = 0.18
    /// Jak daleko od drátu z mapy se přechod barev ještě přijme.
    static let angularReach = 8.0 * .pi / 180

    struct Result {
        /// Deska → snímek v pixelech.
        var matrix: [Double]
        /// Podíl paprsků, na kterých se našel double i triple.
        var coverage: Double
        /// Kolik drátů (ze 40: 20 na doublu, 20 na triplu) dalo přechod barev.
        var wires: Int
        /// Průměrná odchylka bodů od mapy jako zlomek poloměru.
        var error: Double
        /// Body na drátech v pixelech.
        var wirePoints: [SIMD2<Double>]
    }

    /// Dorovná mapu deska → snímek (0…1) na aktuální snímek. Nil, když terč v okolí mapy není.
    /// `flipped`: mapa je ručně otočená o lichý počet segmentů, takže na drátech čeká opačné střídání barev.
    static func track(_ image: ChromaImage, prior: [Double], flipped: Bool = false) -> BoardDetection? {
        let width = Double(image.width), height = Double(image.height)
        guard prior.count == 9, width > 8, height > 8 else { return nil }
        let toPixels: [Double] = [width, 0, 0, 0, height, 0, 0, 0, 1]
        let tones = BoardDetector.tones(image)
        guard !tones.isEmpty,
              let result = refine(tones: tones, width: image.width, height: image.height, prior: PlaneFit.multiply(toPixels, prior), flipped: flipped)
        else { return nil }
        return detection(from: result, width: width, height: height)
    }

    static func detection(from result: Result, width: Double, height: Double) -> BoardDetection? {
        let toUnit: [Double] = [1 / width, 0, 0, 0, 1 / height, 0, 0, 0, 1]
        let matrix = PlaneFit.multiply(toUnit, result.matrix)
        guard let center = PlaneFit.project(matrix, .zero) else { return nil }
        let rim = (0..<48).compactMap { index -> SIMD2<Double>? in
            let angle = Double(index) / 48 * 2 * .pi
            return PlaneFit.project(matrix, SIMD2(cos(angle), sin(angle)) * doubleMid)
        }
        var detection = BoardDetection(
            center: center,
            rim: rim,
            homography: matrix,
            error: result.error,
            boundaries: 20,
            coverage: result.coverage
        )
        detection.points = result.wirePoints.map { SIMD2($0.x / width, $0.y / height) }
        detection.pointsFit = Array(repeating: true, count: detection.points.count)
        detection.tracked = true
        return detection
    }

    /// `prior` je deska → snímek v pixelech. Pár kol: natočení podle drátů, pak okraje prstenců a dráty dohromady.
    static func refine(tones: [UInt8], width: Int, height: Int, prior: [Double], flipped: Bool = false) -> Result? {
        guard tones.count == width * height, PlaneFit.invert(prior) != nil else { return nil }
        var matrix = prior
        var last: Result?
        var settled = false
        var lastChanges: [Double] = []
        for _ in 0..<12 {
            guard let radius = pixelRadius(matrix), radius > 12 else { return nil }
            var sampler = Sampler(tones: tones, width: width, height: height, matrix: matrix)

            // 1. Natočení: o kolik jsou přechody barev posunuté proti drátům z mapy.
            var arcs = wireCrossings(sampler, flipped: flipped)
            if arcs.count >= 8 {
                let offsets = arcs.map { $0.observed - $0.model }.sorted()
                let shift = offsets[offsets.count / 2]
                // Jen když se přechody shodnou. Dokud prstence nesedí, jsou přechody rozházené a natočení by ujelo.
                let spread = offsets[offsets.count * 3 / 4] - offsets[offsets.count / 4]
                if abs(shift) > 0.05 * .pi / 180, spread < 3 * .pi / 180 {
                    matrix = PlaneFit.multiply(matrix, rotation(shift))
                    sampler.matrix = matrix
                    arcs = wireCrossings(sampler, flipped: flipped)
                }
            }

            // 2. Okraje prstenců (střed, velikost, perspektiva) a dráty (natočení) dohromady.
            //    Po velkém posunu dráty zatím nesedí; první kolo srovná prstence a další už je najde.
            let rings = ringEdges(sampler, radius: radius)
            guard rings.found >= rayCount / 4 else { return nil }
            var board: [SIMD2<Double>] = rings.board
            var image: [SIMD2<Double>] = rings.image
            // Dráty jediné drží natočení, proto mají větší váhu.
            for arc in arcs {
                for _ in 0..<6 {
                    board.append(SIMD2(cos(arc.model), sin(arc.model)) * arc.radius)
                    image.append(arc.image)
                }
            }
            // Bull: červený střed se zeleným kroužkem. Drží střed mapy, jinak může střed ujet,
            // i když vnější double sedí (pak se pole kolem drátů zapisují posunutě).
            var pinned = 0
            if let center = PlaneFit.project(matrix, .zero),
               let bull = BoardDetector.bullBlob(tones, width: width, height: height, near: center, radius: radius * doubleMid),
               simd_distance(bull, center) < radius * 0.25 {
                pinned = 24
                for _ in 0..<pinned {
                    board.append(.zero)
                    image.append(bull)
                }
            }
            guard board.count >= 40,
                  let fitted = robustFit(
                    board: board, image: image, sliding: rings.board.count, pinned: pinned, start: matrix, radius: radius
                  ) else { return nil }
            let change = drift(from: matrix, to: fitted.matrix) / radius
            matrix = fitted.matrix
            last = Result(
                matrix: matrix,
                coverage: Double(rings.found) / Double(rayCount),
                wires: Set(arcs.map { "\($0.wire)-\($0.radius)" }).count,
                error: fitted.rms / radius,
                wirePoints: arcs.map(\.image)
            )
            if change < 0.002, arcs.count >= 12 { settled = true; break }
            // Skutečná kamera má šum: mapa se mezi koly může chvět o pixel, i když už sedí.
            lastChanges.append(change)
        }
        if !settled, lastChanges.count >= 3, lastChanges.suffix(3).allSatisfy({ $0 < 0.006 }) { settled = true }
        // Mapa, která se ještě hýbe, je napůl cesty. Radši nic než pole vedle.
        guard settled, let last, last.wires >= 12, last.coverage >= 0.4, last.error < 0.025 else { return nil }
        // Velikost terče se mezi snímky nemůže změnit skokem.
        guard let before = pixelRadius(prior), let after = pixelRadius(last.matrix), (0.75...1.33).contains(after / before) else { return nil }
        return last
    }

    // MARK: Okraje prstenců

    private struct Sampler {
        var tones: [UInt8]
        var width: Int
        var height: Int
        var matrix: [Double]

        /// 0 = nic, 1 = červená, 2 = zelená, 255 = mimo snímek.
        func tone(_ board: SIMD2<Double>) -> UInt8 {
            guard let point = PlaneFit.project(matrix, board), point.x >= 0, point.y >= 0 else { return 255 }
            let x = Int(point.x), y = Int(point.y)
            guard x < width, y < height else { return 255 }
            return tones[y * width + x]
        }

        func image(_ board: SIMD2<Double>) -> SIMD2<Double>? { PlaneFit.project(matrix, board) }
    }

    private struct Run {
        var start: Double
        var end: Double
        var mid: Double { (start + end) / 2 }
        var thickness: Double { end - start }
    }

    private static func ringEdges(_ sampler: Sampler, radius: Double) -> (board: [SIMD2<Double>], image: [SIMD2<Double>], found: Int) {
        // Krok asi půl pixelu.
        let step = max(0.0015, 0.5 / radius)
        let from = tripleEdges.inner - radialReach - 0.03
        let to = doubleEdges.outer + radialReach + 0.03
        var board: [SIMD2<Double>] = []
        var image: [SIMD2<Double>] = []
        var found = 0
        for index in 0..<rayCount {
            let angle = (Double(index) + 0.5) / Double(rayCount) * 2 * .pi
            // Těsně u drátu se barvy střídají, okraj prstence tam není čistý.
            let nearest = wireAngle(nearest: angle)
            if abs(BoardDetector.wrap(angle - nearest)) < 1.2 * .pi / 180 { continue }
            let direction = SIMD2(cos(angle), sin(angle))
            var runs: [Run] = []
            var open: Run?
            var gap = 0
            var outside = false
            var r = from
            while r <= to {
                let tone = sampler.tone(direction * r)
                if tone == 255 { outside = true; break }
                if tone != 0 {
                    if open == nil { open = Run(start: r, end: r) }
                    open?.end = r
                    gap = 0
                } else if let run = open {
                    gap += 1
                    if Double(gap) * step > 0.012 {
                        runs.append(run)
                        open = nil
                        gap = 0
                    }
                }
                r += step
            }
            if let open { runs.append(open) }
            if outside { continue }
            let triple = pick(runs, mid: tripleMid, step: step)
            let double = pick(runs, mid: doubleMid, step: step)
            guard let triple, let double else { continue }
            // Poměr poloměrů doublu a triplu se perspektivou mění jen málo.
            let ratio = double.mid / max(triple.mid, 0.01)
            guard abs(ratio / (doubleMid / tripleMid) - 1) < 0.12 else { continue }
            found += 1
            let pairs: [(observed: Double, model: Double)] = [
                (triple.start - step / 2, tripleEdges.inner), (triple.end + step / 2, tripleEdges.outer),
                (double.start - step / 2, doubleEdges.inner), (double.end + step / 2, doubleEdges.outer)
            ]
            for pair in pairs {
                guard let seen = sampler.image(direction * pair.observed) else { continue }
                board.append(direction * pair.model)
                image.append(seen)
            }
        }
        return (board, image, found)
    }

    /// Barevný úsek nejblíž čekanému prstenci se správnou tloušťkou.
    private static func pick(_ runs: [Run], mid: Double, step: Double) -> Run? {
        let expected = 0.047
        return runs
            .filter { abs($0.mid - mid) <= radialReach && (0.024...0.085).contains($0.thickness + step) }
            .min { abs($0.mid - mid) + abs($0.thickness - expected) < abs($1.mid - mid) + abs($1.thickness - expected) }
    }

    // MARK: Dráty

    private struct Crossing {
        var wire: Int
        var radius: Double
        /// Úhel drátu na desce.
        var model: Double
        /// Úhel přechodu barev podle současné mapy.
        var observed: Double
        var image: SIMD2<Double>
    }

    /// Úhel drátu `index` na desce: mezi segmentem `index - 1` a `index` (20 = segment 0 nahoře).
    static func wireAngle(_ index: Int) -> Double { (-99 + 18 * Double(index)) * .pi / 180 }

    private static func wireAngle(nearest angle: Double) -> Double {
        let index = Int(((angle * 180 / .pi + 99) / 18).rounded())
        return wireAngle(index)
    }

    /// Přechody červená ↔ zelená po obvodu doublu a triplu, přiřazené k nejbližšímu drátu se stejným směrem přechodu.
    private static func wireCrossings(_ sampler: Sampler, flipped: Bool) -> [Crossing] {
        var result: [Crossing] = []
        for ring in [doubleMid, tripleMid] {
            // Tři stopy přes šířku prstence. Přechod platí, když se na něm shodnou aspoň dvě.
            let lanes = [ring - 0.012, ring, ring + 0.012]
            var perLane: [[(angle: Double, toRed: Bool)]] = []
            for lane in lanes {
                var colors = [UInt8](repeating: 0, count: arcSteps)
                for step in 0..<arcSteps {
                    let angle = Double(step) / Double(arcSteps) * 2 * .pi
                    let tone = sampler.tone(SIMD2(cos(angle), sin(angle)) * lane)
                    colors[step] = tone == 255 ? 0 : tone
                }
                perLane.append(transitions(colors))
            }
            guard let reference = perLane.max(by: { $0.count < $1.count }) else { continue }
            for crossing in reference {
                var angles = [crossing.angle]
                for lane in perLane where !lane.isEmpty {
                    if let match = lane.min(by: { abs(BoardDetector.wrap($0.angle - crossing.angle)) < abs(BoardDetector.wrap($1.angle - crossing.angle)) }),
                       match.toRed == crossing.toRed,
                       abs(BoardDetector.wrap(match.angle - crossing.angle)) < 1.0 * .pi / 180,
                       match.angle != crossing.angle {
                        angles.append(match.angle)
                    }
                }
                guard angles.count >= 2 else { continue }
                let observed = circularMean(angles)
                // Drát `index`: segment index-1 → index po směru hodin. Sudé segmenty (20, 18, 13…) mají červený double i triple.
                let index = Int(((observed * 180 / .pi + 99) / 18).rounded())
                let wire = ((index % 20) + 20) % 20
                let model = wireAngle(index)
                guard abs(BoardDetector.wrap(observed - model)) <= angularReach else { continue }
                guard let image = sampler.image(SIMD2(cos(observed), sin(observed)) * ring) else { continue }
                let item = Crossing(wire: wire, radius: ring, model: model, observed: model + BoardDetector.wrap(observed - model), image: image)
                if ((wire % 2 == 0) == crossing.toRed) != flipped { result.append(item) }
            }
        }
        // Na jednom drátu jen jeden přechod na prstenec. Dva znamenají šipku nebo odlesk.
        var unique: [String: Crossing] = [:]
        var duplicate = Set<String>()
        for crossing in result {
            let key = "\(crossing.wire)-\(crossing.radius)"
            if unique[key] != nil { duplicate.insert(key) } else { unique[key] = crossing }
        }
        return unique.filter { !duplicate.contains($0.key) }.map(\.value)
    }

    /// Hranice mezi červeným a zeleným úsekem. Krátké díry (bez barvy) se přeskočí, krátké ostrůvky se ignorují.
    private static func transitions(_ colors: [UInt8]) -> [(angle: Double, toRed: Bool)] {
        let count = colors.count
        let unit = 2 * Double.pi / Double(count)
        // Úseky jedné barvy.
        struct Span { var start: Int; var end: Int; var red: Bool }
        var spans: [Span] = []
        var index = 0
        while index < count {
            let tone = colors[index]
            guard tone != 0 else { index += 1; continue }
            var end = index
            while end + 1 < count, colors[end + 1] == tone { end += 1 }
            spans.append(Span(start: index, end: end, red: tone == 1))
            index = end + 1
        }
        // Ostrůvky kratší než 1,5° (odlesk, šipka) pryč, pak spojit sousedy stejné barvy.
        let minimum = Int(1.5 * .pi / 180 / unit)
        spans = spans.filter { $0.end - $0.start + 1 >= minimum }
        var merged: [Span] = []
        for span in spans {
            if var last = merged.last, last.red == span.red {
                last.end = span.end
                merged[merged.count - 1] = last
            } else {
                merged.append(span)
            }
        }
        if merged.count > 1, merged[0].red == merged[merged.count - 1].red {
            let first = merged.removeFirst()
            merged[merged.count - 1].end = first.end + count
        }
        guard merged.count >= 2 else { return [] }
        var result: [(angle: Double, toRed: Bool)] = []
        for position in merged.indices {
            let current = merged[position]
            let next = merged[(position + 1) % merged.count]
            var nextStart = next.start
            while nextStart < current.end { nextStart += count }
            let gap = nextStart - current.end - 1
            // Mezi barvami smí být jen drát, ne celý kus bez barvy.
            guard Double(gap) * unit <= 1.5 * .pi / 180 else { continue }
            let middle = (Double(current.end) + Double(nextStart)) / 2 + 0.5
            result.append((BoardDetector.wrap(middle * unit), next.red))
        }
        return result
    }

    private static func circularMean(_ angles: [Double]) -> Double {
        let sum = angles.reduce(SIMD2<Double>.zero) { $0 + SIMD2(cos($1), sin($1)) }
        return atan2(sum.y, sum.x)
    }

    // MARK: Mapa

    /// Nejmenší čtverce s vyřazením bodů, které nesedí. Prvních `sliding` bodů leží na prstencích: smí po nich
    /// klouzat (počítá se jen vzdálenost od kružnice), natočení drží dráty. Jinak by mapa lpěla na úhlech staré mapy.
    private static func robustFit(
        board model: [SIMD2<Double>], image: [SIMD2<Double>], sliding: Int, pinned: Int = 0, start: [Double], radius: Double
    ) -> (matrix: [Double], rms: Double)? {
        var board = model
        var matrix = start
        var keep = Array(board.indices)
        func slide() {
            guard let inverse = PlaneFit.invert(matrix) else { return }
            for index in 0..<sliding {
                guard let seen = PlaneFit.project(inverse, image[index]), simd_length(seen) > 0.1 else { continue }
                board[index] = simd_normalize(seen) * simd_length(model[index])
            }
        }
        for pass in 0..<8 {
            guard let fit = PlaneFit.homography(board: keep.map { board[$0] }, image: keep.map { image[$0] }) else { return nil }
            matrix = fit
            slide()
            guard pass >= 2 else { continue }
            let errors = keep.map { PlaneFit.distance(matrix, board[$0], image[$0]) }
            let typical = errors.sorted()[errors.count / 2]
            let limit = max(typical * 3, radius * 0.006)
            // Posledních `pinned` bodů (bull) se nevyřazuje nikdy.
            let next = zip(keep, errors).filter { $0.1 <= limit || $0.0 >= board.count - pinned }.map(\.0)
            if next.count >= 40 { keep = next }
        }
        let errors = keep.map { PlaneFit.distance(matrix, board[$0], image[$0]) }
        let rms = (errors.reduce(0) { $0 + $1 * $1 } / Double(max(errors.count, 1))).squareRoot()
        return (matrix, rms)
    }

    /// Průměrný poloměr vnějšího doublu v pixelech.
    static func pixelRadius(_ matrix: [Double]) -> Double? {
        guard let center = PlaneFit.project(matrix, .zero) else { return nil }
        let rim = (0..<16).compactMap { index -> Double? in
            let angle = Double(index) / 16 * 2 * .pi
            return PlaneFit.project(matrix, SIMD2(cos(angle), sin(angle))).map { simd_distance($0, center) }
        }
        guard rim.count == 16 else { return nil }
        return rim.reduce(0, +) / 16
    }

    /// Jak daleko se pohnuly body desky mezi dvěma mapami (průměr v pixelech).
    static func drift(from lhs: [Double], to rhs: [Double]) -> Double {
        let anchors = BoardTrack.boardAnchors
        let pairs = anchors.compactMap { point -> Double? in
            guard let a = PlaneFit.project(lhs, point), let b = PlaneFit.project(rhs, point) else { return nil }
            return simd_distance(a, b)
        }
        guard !pairs.isEmpty else { return .infinity }
        return pairs.reduce(0, +) / Double(pairs.count)
    }

    /// Předchozí mapa (0…1) přesunutá a zvětšená na terč, který barvy najdou teď. Natočení a sklon zůstanou.
    /// Výchozí bod pro dorovnání po velkém posunu terče nebo kamery, kdy hranice segmentů nevyjdou.
    static func recentred(_ prior: [Double], in image: ChromaImage) -> [Double]? {
        guard let scan = BoardDetector.scan(image) else { return nil }
        let width = Double(image.width), height = Double(image.height)
        let pixels = PlaneFit.multiply([width, 0, 0, 0, height, 0, 0, 0, 1], prior)
        guard let center = PlaneFit.project(pixels, .zero), let radius = pixelRadius(pixels), radius > 1 else { return nil }
        let scale = scan.radius / (radius * doubleMid)
        guard scale.isFinite, (0.4...2.5).contains(scale) else { return nil }
        let move: [Double] = [scale, 0, scan.center.x - scale * center.x, 0, scale, scan.center.y - scale * center.y, 0, 0, 1]
        return PlaneFit.multiply([1 / width, 0, 0, 0, 1 / height, 0, 0, 0, 1], PlaneFit.multiply(move, pixels))
    }

    /// Otočení desky o `angle` (kladně po směru hodin v obraze, y dolů).
    static func rotation(_ angle: Double) -> [Double] {
        [cos(angle), -sin(angle), 0, sin(angle), cos(angle), 0, 0, 0, 1]
    }

    /// Ze dvaceti možných otočení mapy `found` (o celé segmenty) vybere to, které je nejblíž `reference`.
    /// Barvy neřeknou, kde je 20; předchozí mapa ano.
    static func aligned(_ found: [Double], to reference: [Double]) -> (matrix: [Double], deviation: Double)? {
        let anchors = BoardTrack.boardAnchors
        let target = anchors.compactMap { PlaneFit.project(reference, $0) }
        guard target.count == anchors.count else { return nil }
        var best: (matrix: [Double], deviation: Double)?
        for step in 0..<20 {
            let matrix = PlaneFit.multiply(found, rotation(Double(step) * 18 * .pi / 180))
            let points = anchors.compactMap { PlaneFit.project(matrix, $0) }
            guard points.count == target.count else { continue }
            let deviation = zip(points, target).reduce(0) { $0 + simd_distance($1.0, $1.1) } / Double(points.count)
            if best == nil || deviation < best!.deviation { best = (matrix, deviation) }
        }
        return best
    }

    /// Posun mapy (obraz 0…1), do kterého jde o šum sledování, ne o pohyb kamery.
    static let jitter = 0.0025

    /// Ustálená mapa: drobné výkyvy sledování se průměrují (mřížka jasu pak nepoblikává na hranách polí),
    /// skutečný pohyb kamery se převezme hned.
    static func smoothed(_ current: [Double]?, toward next: [Double]) -> [Double] {
        guard let current, current.count == 9 else { return next }
        let anchors = BoardTrack.boardAnchors
        guard drift(from: current, to: next) < jitter else { return next }
        let from = anchors.compactMap { PlaneFit.project(current, $0) }
        let to = anchors.compactMap { PlaneFit.project(next, $0) }
        guard from.count == anchors.count, to.count == anchors.count else { return next }
        let mixed = zip(from, to).map { $0 + ($1 - $0) * 0.25 }
        return PlaneFit.homography(board: anchors, image: mixed) ?? next
    }
}

/// Čísla polí podle nápisů na terči. Sledování drží mapu z minulé polohy a barvy neřeknou, kde je 20.
/// Kdyby se mapa někdy chytila o segment vedle, čísla na kroužku kolem terče to prozradí a mapa se pootočí zpátky.
nonisolated struct BoardLabels {
    /// Hlasy za posun čísel (v segmentech, po směru hodin) z posledních čtení: číslo → posun.
    private(set) var votes: [(value: Int, offset: Int)] = []

    /// Kolik různých čísel musí shodně ukázat posun, než se mapa pootočí.
    static let needed = 3

    /// O kolik segmentů jsou čísla mapy posunutá proti nápisům. `numbers` v obrazu kamery (0…1).
    static func offsets(_ numbers: [BoardDetector.Number], camera: [Double]) -> [(value: Int, offset: Int)] {
        guard let inverse = PlaneFit.invert(camera) else { return [] }
        return numbers.compactMap { number in
            guard let board = PlaneFit.project(inverse, number.point), let truth = BoardDetector.sectors.firstIndex(of: number.value) else { return nil }
            let radius = simd_length(board)
            // Čísla jsou na kroužku za doublem.
            guard (1.0...1.6).contains(radius) else { return nil }
            var angle = atan2(board.y, board.x) + .pi / 2 + .pi / 20
            angle = angle.truncatingRemainder(dividingBy: 2 * .pi)
            if angle < 0 { angle += 2 * .pi }
            let shown = min(19, Int(angle / (2 * .pi / 20)))
            return (number.value, ((shown - truth) % 20 + 20) % 20)
        }
    }

    /// Přidá jedno čtení. Vrátí posun (v segmentech), o který se má mapa pootočit, nebo nil.
    mutating func add(_ found: [(value: Int, offset: Int)]) -> Int? {
        votes = Array((votes + found).suffix(24))
        var support: [Int: Set<Int>] = [:]
        for vote in votes { support[vote.offset, default: []].insert(vote.value) }
        guard let best = support.max(by: { $0.value.count < $1.value.count }), best.key != 0,
              best.value.count >= Self.needed,
              best.value.count > 2 * (support[0]?.count ?? 0) else { return nil }
        return best.key
    }

    mutating func reset() { votes = [] }

    /// Mapa, ve které jsou čísla posunutá o `offset` segmentů zpátky na místo.
    static func relabel(_ camera: [Double], by offset: Int) -> [Double] {
        PlaneFit.multiply(camera, BoardRefiner.rotation(Double(offset) * 18 * .pi / 180))
    }
}

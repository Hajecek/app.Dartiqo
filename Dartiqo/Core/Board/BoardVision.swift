import CoreGraphics
import Foundation
import simd

/// Obraz z kamery (po otočení na výšku) a výřez, který vidí náhled s `resizeAspectFill`.
struct VisionFrame: Equatable {
    var bufferWidth: Double
    var bufferHeight: Double
    var previewWidth: Double
    var previewHeight: Double

    var bufferAspect: Double { bufferWidth / max(bufferHeight, 1) }
    var previewAspect: Double { previewWidth / max(previewHeight, 1) }
    private var cropsSides: Bool { bufferAspect > previewAspect + 0.000_1 }

    func previewPoint(_ buffer: NormPoint) -> NormPoint {
        if cropsSides {
            let scale = bufferAspect / previewAspect
            return NormPoint(x: buffer.x * scale - (scale - 1) / 2, y: buffer.y)
        }
        let scale = previewAspect / max(bufferAspect, 0.000_1)
        return NormPoint(x: buffer.x, y: buffer.y * scale - (scale - 1) / 2)
    }

    func bufferPoint(_ preview: NormPoint) -> NormPoint {
        if cropsSides {
            let scale = bufferAspect / previewAspect
            return NormPoint(x: (preview.x + (scale - 1) / 2) / scale, y: preview.y)
        }
        let scale = previewAspect / max(bufferAspect, 0.000_1)
        return NormPoint(x: preview.x, y: (preview.y + (scale - 1) / 2) / scale)
    }

    func previewRadius(bufferRadius: Double) -> Double {
        guard cropsSides else { return bufferRadius }
        return bufferRadius * (bufferAspect / previewAspect)
    }
}

enum BoardReadiness: Equatable {
    case searching, edge, aligned
}

struct BoardSolution: Equatable {
    var center: NormPoint
    /// Vnější double v náhledu. Kreslí se, dokud nesedí segmenty.
    var rim: [NormPoint]
    /// Hotová mapa, když barvy segmentů daly všech 20 hranic.
    var calibration: BoardCalibration?
    /// Rozpoznané body na drátech v náhledu a jestli sedí na mapě.
    var points: [DetectedPoint] = []
    /// Rozpoznání tohoto snímku (0…1).
    var score = 0.0
    var coverage = 0.0
    var boundaries = 0
    /// Přesnost mapy (0…1), 0 když mapa není.
    var fit = 0.0
}

struct DetectedPoint: Equatable {
    var point: NormPoint
    var fits: Bool
}

/// Rozpoznání terče pro obrazovku kalibrace, vyhlazené přes několik snímků.
struct Recognition: Equatable {
    /// Celkové procento (0…1).
    var overall = 0.0
    var edge = 0.0
    var segments = 0.0
    var fit = 0.0
    var stability = 0.0
    var boundaries = 0
    var pointsFound = 0
    var pointsFitting = 0

    var percent: Int { Int((overall * 100).rounded()) }

    var verdict: String {
        switch overall {
        case 0.9...: "Výborné"
        case 0.75..<0.9: "Dobré"
        case 0.5..<0.75: "Slabé"
        case 0.01..<0.5: "Nejisté"
        default: "Nenalezeno"
        }
    }
}

/// Převede nález z kamery do souřadnic náhledu.
enum BoardVision {
    static func solve(_ detection: BoardDetection?, frame: VisionFrame) -> BoardSolution? {
        guard let detection, detection.rim.count >= 12 else { return nil }
        let preview = { (point: SIMD2<Double>) in frame.previewPoint(NormPoint(x: point.x, y: point.y)) }
        var solution = BoardSolution(center: preview(detection.center), rim: detection.rim.map(preview), calibration: nil)
        solution.points = zip(detection.points, detection.pointsFit).map { DetectedPoint(point: preview($0), fits: $1) }
        solution.score = detection.score
        solution.coverage = detection.coverage
        solution.boundaries = detection.boundaries
        solution.fit = detection.homography == nil ? 0 : max(0, min(1, 1 - (detection.error - 0.004) / 0.026))
        if let matrix = detection.homography {
            solution.calibration = BoardCalibration(
                homography: PlaneFit.multiply(previewTransform(frame), matrix),
                previewAspect: frame.previewAspect
            )
        }
        return solution
    }

    /// `previewPoint` je po osách lineární, takže jde zapsat jako matice.
    static func previewTransform(_ frame: VisionFrame) -> [Double] {
        let origin = frame.previewPoint(NormPoint(x: 0, y: 0))
        let right = frame.previewPoint(NormPoint(x: 1, y: 0))
        let down = frame.previewPoint(NormPoint(x: 0, y: 1))
        return [right.x - origin.x, 0, origin.x, 0, down.y - origin.y, origin.y, 0, 0, 1]
    }

    static func wrap(_ degrees: Double) -> Double {
        var value = degrees.truncatingRemainder(dividingBy: 360)
        if value > 180 { value -= 360 }
        if value < -180 { value += 360 }
        return value
    }
}

struct BoardTrack: Equatable {
    var calibration = BoardCalibration.draft
    var rim: [NormPoint] = []
    var readiness: BoardReadiness = .searching
    var status = "Namiř kameru na celý terč."
    var wantsSave = false
    var recognition = Recognition()
    /// Body na drátech z posledního snímku.
    var points: [DetectedPoint] = []
    /// Ruční posun o celé segmenty, kdyby 20 nebyla nahoře.
    private(set) var turn = 0
    private var keypoints: [SIMD2<Double>] = []
    private var edgeStreak = 0
    private var segmentStreak = 0
    private var saved = false

    /// Body desky, přes které se mapa vyhlazuje mezi snímky: bull, double a triple na každém drátu.
    private static let anchors: [SIMD2<Double>] = {
        var points: [SIMD2<Double>] = [.zero]
        for index in 0..<20 {
            let angle = (-90 + 18 * Double(index) - 9) * .pi / 180
            points.append(SIMD2(cos(angle), sin(angle)))
            points.append(SIMD2(cos(angle), sin(angle)) * 0.6)
        }
        return points
    }()

    var hasMap: Bool { calibration.homography != nil && readiness == .aligned }

    /// Body desky pro porovnání dvou map.
    static var boardAnchors: [SIMD2<Double>] { anchors }

    mutating func reset() { self = BoardTrack() }

    mutating func markSaved() {
        saved = true
        wantsSave = false
        if readiness == .aligned { status = "Terč je nastavený. Telefon už nepřemisťuj." }
    }

    /// Otočí čísla o jeden segment. Mapa zůstane, jen se přejmenují pole.
    mutating func rotate(by steps: Int) {
        turn = (turn + steps + 20) % 20
        saved = false
        refit()
        if readiness == .aligned { wantsSave = true }
    }

    mutating func ingest(_ solution: BoardSolution?) {
        if let solution {
            edgeStreak = min(edgeStreak + 1, 12)
            rim = solution.rim
        } else {
            edgeStreak = max(0, edgeStreak - 1)
        }

        if let matrix = solution?.calibration?.homography {
            let next = Self.anchors.compactMap { PlaneFit.project(matrix, $0) }
            if next.count == Self.anchors.count {
                if keypoints.count == next.count, Self.deviation(keypoints, next) < 0.03 {
                    let gain = segmentStreak < 3 ? 0.5 : 0.25
                    keypoints = zip(keypoints, next).map { $0 + ($1 - $0) * gain }
                    segmentStreak = min(segmentStreak + 1, 12)
                } else {
                    keypoints = next
                    segmentStreak = 1
                    saved = false
                }
                calibration.previewAspect = solution?.calibration?.previewAspect ?? calibration.previewAspect
                refit()
            }
        } else {
            segmentStreak = max(0, segmentStreak - 1)
        }

        if segmentStreak >= 3 {
            readiness = .aligned
        } else if edgeStreak >= 2 {
            readiness = .edge
        } else if edgeStreak == 0, segmentStreak == 0 {
            readiness = .searching
        }

        updateRecognition(solution)

        switch readiness {
        case .searching:
            status = "Namiř kameru na celý terč."
        case .edge:
            status = "Terč vidím. Hledám hranice segmentů."
        case .aligned:
            if !saved, segmentStreak >= 8 { wantsSave = true }
            status = saved ? "Terč je nastavený. Telefon už nepřemisťuj." : "Mapa sedí na drátech. Můžeš uložit."
        }
    }

    /// Procento rozpoznání: průměr posledních snímků, krát stabilita mapy.
    private mutating func updateRecognition(_ solution: BoardSolution?) {
        let gain = 0.3
        func blend(_ old: Double, _ new: Double) -> Double { old + (new - old) * gain }
        let segments = solution.map { $0.boundaries == 20 ? 1 : max(0, 1 - Double(abs($0.boundaries - 20)) / 10) * 0.6 } ?? 0
        recognition.edge = blend(recognition.edge, solution.map { min(1, $0.coverage / 0.85) } ?? 0)
        recognition.segments = blend(recognition.segments, segments)
        recognition.fit = blend(recognition.fit, solution?.fit ?? 0)
        recognition.stability = min(1, Double(segmentStreak) / 8)
        recognition.boundaries = solution?.boundaries ?? 0
        points = solution?.points ?? []
        recognition.pointsFound = points.count
        recognition.pointsFitting = points.filter(\.fits).count
        let frame = 0.25 * recognition.edge + 0.3 * recognition.segments + 0.45 * recognition.fit
        recognition.overall = frame * (0.7 + 0.3 * recognition.stability)
    }

    private mutating func refit() {
        guard keypoints.count == Self.anchors.count,
              var matrix = PlaneFit.homography(board: Self.anchors, image: keypoints) else { return }
        if turn != 0 {
            let angle = Double(turn) * 18 * .pi / 180
            matrix = PlaneFit.multiply(matrix, [cos(angle), -sin(angle), 0, sin(angle), cos(angle), 0, 0, 0, 1])
        }
        if let next = BoardCalibration(homography: matrix, previewAspect: calibration.previewAspect) {
            calibration = next.sanitized()
        }
    }

    private static func deviation(_ lhs: [SIMD2<Double>], _ rhs: [SIMD2<Double>]) -> Double {
        zip(lhs, rhs).reduce(0) { $0 + simd_distance($1.0, $1.1) } / Double(max(lhs.count, 1))
    }
}

struct CalibrationGauge: Equatable, Identifiable {
    var id: String { title }
    var title: String
    /// 0…1
    var value: Double
    var hint: String
    var isGood: Bool { value >= 0.7 }
}

/// Navádění při kalibraci: jak velký je terč ve snímku, jestli je uprostřed a jestli telefon míří čelně.
enum CalibrationGuide {
    static func gauges(for track: BoardTrack) -> [CalibrationGauge] {
        let calibration = track.calibration
        let aspect = max(calibration.previewAspect, 0.01)
        var center: NormPoint?
        var radius = 0.0
        if track.readiness == .aligned {
            center = calibration.center
            radius = calibration.radius
        } else if track.readiness == .edge, track.rim.count > 8 {
            let mean = NormPoint(
                x: track.rim.map(\.x).reduce(0, +) / Double(track.rim.count),
                y: track.rim.map(\.y).reduce(0, +) / Double(track.rim.count)
            )
            center = mean
            radius = track.rim.map { hypot($0.x - mean.x, ($0.y - mean.y) / aspect) }.reduce(0, +) / Double(track.rim.count)
        }
        guard let center else {
            return [
                CalibrationGauge(title: "Rámeček", value: 0, hint: "Hledám terč"),
                CalibrationGauge(title: "Střed", value: 0, hint: "Hledám terč"),
                CalibrationGauge(title: "Úhel", value: 0, hint: "Hledám terč")
            ]
        }

        let fill = radius * 1.25 * 2
        let frame = clamp(1 - abs(fill - 0.9) / 0.45)
        let frameHint = fill < 0.72 ? "Přibliž" : fill > 1.05 ? "Oddal" : "Vypadá dobře"

        let dx = center.x - 0.5
        let dy = (center.y - 0.5) / aspect
        let middle = clamp(1 - hypot(dx, dy) / 0.3)
        let middleHint: String
        if middle >= 0.8 {
            middleHint = "Vypadá dobře"
        } else if abs(dx) >= abs(dy) {
            middleHint = dx < 0 ? "Namiř doleva" : "Namiř doprava"
        } else {
            middleHint = dy < 0 ? "Namiř výš" : "Namiř níž"
        }

        guard track.readiness == .aligned else {
            return [
                CalibrationGauge(title: "Rámeček", value: frame, hint: frameHint),
                CalibrationGauge(title: "Střed", value: middle, hint: middleHint),
                CalibrationGauge(title: "Úhel", value: 0, hint: "Čtu segmenty")
            ]
        }
        let rotation = BoardVision.wrap(calibration.rotationDegrees - Double(track.turn) * 18)
        let tilt = calibration.tiltRatio
        let turnScore = clamp(1 - abs(rotation) / 15)
        let tiltScore = clamp((tilt - 0.6) / 0.35)
        let angleHint: String
        if abs(rotation) > 3, turnScore <= tiltScore {
            angleHint = rotation > 0 ? "Otoč doprava" : "Otoč doleva"
        } else if tilt < 0.9 {
            angleHint = "Postav čelněji"
        } else {
            angleHint = "Vypadá dobře"
        }
        return [
            CalibrationGauge(title: "Rámeček", value: frame, hint: frameHint),
            CalibrationGauge(title: "Střed", value: middle, hint: middleHint),
            CalibrationGauge(title: "Úhel", value: min(turnScore, tiltScore), hint: angleHint)
        ]
    }

    private static func clamp(_ value: Double) -> Double { min(1, max(0, value)) }

    /// Jedna rada, co udělat teď. Bere nejslabší z navádění.
    static func advice(for track: BoardTrack) -> CalibrationAdvice {
        switch track.readiness {
        case .searching:
            return CalibrationAdvice(text: "Namiř kameru na celý terč", symbol: "viewfinder", isDone: false)
        case .edge, .aligned:
            let weakest = gauges(for: track).filter { !$0.isGood }.min { $0.value < $1.value }
            if let weakest, let advice = advice(for: weakest.hint) { return advice }
            if track.readiness == .edge {
                return CalibrationAdvice(text: "Drž telefon v klidu, hledám segmenty", symbol: "hand.raised", isDone: false)
            }
            if track.recognition.stability < 1 {
                return CalibrationAdvice(text: "Drž telefon v klidu, ladím mapu", symbol: "hand.raised", isDone: false)
            }
            return CalibrationAdvice(text: "Mapa sedí, ulož ji", symbol: "checkmark.circle.fill", isDone: true)
        }
    }

    private static func advice(for hint: String) -> CalibrationAdvice? {
        let symbol: String
        let text: String
        switch hint {
        case "Přibliž": (symbol, text) = ("plus.magnifyingglass", "Přibliž terč, ať vyplní čtverec")
        case "Oddal": (symbol, text) = ("minus.magnifyingglass", "Oddal, ať jsou vidět i čísla")
        case "Namiř doleva": (symbol, text) = ("arrow.left", "Namiř kameru víc doleva")
        case "Namiř doprava": (symbol, text) = ("arrow.right", "Namiř kameru víc doprava")
        case "Namiř výš": (symbol, text) = ("arrow.up", "Namiř kameru výš")
        case "Namiř níž": (symbol, text) = ("arrow.down", "Namiř kameru níž")
        case "Otoč doprava": (symbol, text) = ("rotate.right", "Natoč telefon doprava")
        case "Otoč doleva": (symbol, text) = ("rotate.left", "Natoč telefon doleva")
        case "Postav čelněji": (symbol, text) = ("iphone", "Postav telefon víc čelně k terči")
        default: return nil
        }
        return CalibrationAdvice(text: text, symbol: symbol, isDone: false)
    }
}

struct CalibrationAdvice: Equatable {
    var text: String
    var symbol: String
    var isDone: Bool
}

/// Šipky trčí z terče kolmo. V obraze tak všechny míří k jednomu úběžníku kolmice na terč a hrot je konec blíž k němu.
enum DartAxis {
    /// Ohnisko širokého objektivu iPhonu v jednotkách delší strany obrazu.
    static let focal = 0.73

    /// Úběžník kolmice na terč v obrazu kamery (0…1). Nil, když je telefon skoro přesně čelně.
    static func vanishingPoint(camera: [Double], aspect: Double, zoom: Double = 1) -> NormPoint? {
        guard camera.count == 9, aspect > 0 else { return nil }
        let long = max(aspect, 1)
        let sx = aspect / long, sy = 1 / long
        let toCentered = [sx, 0, -0.5 * sx, 0, sy, -0.5 * sy, 0, 0, 1]
        let m = PlaneFit.multiply(toCentered, camera)
        let f = focal * max(1, zoom)
        func ray(_ column: Int) -> SIMD3<Double> {
            simd_normalize(SIMD3(m[column] / f, m[3 + column] / f, m[6 + column]))
        }
        let normal = simd_cross(ray(0), ray(1))
        guard abs(normal.z) > 1e-6 else { return nil }
        let x = f * normal.x / normal.z
        let y = f * normal.y / normal.z
        guard x.isFinite, y.isFinite, hypot(x, y) < 50 else { return nil }
        return NormPoint(x: x / sx + 0.5, y: y / sy + 0.5)
    }
}

/// Hledání šipek v rozdílu jasu proti prázdnému terči. Souřadnice jsou v mřížce jasu (0…1), buňky čtvercové.
enum DartBlobs {
    struct Tip: Equatable {
        var x: Double
        var y: Double
        /// Velikost skvrny v buňkách. Větší skvrna je spíš šipka než stín nebo šum.
        var cells = 0
    }

    /// Typický posun jasu proti referenci. Odečte se, aby změna světla nebo expozice nevypadala jako šipka.
    static func shift(_ current: [UInt8], _ reference: [UInt8], region: [Bool]? = nil) -> Int {
        guard current.count == reference.count, !current.isEmpty else { return 0 }
        var histogram = [Int](repeating: 0, count: 511)
        var total = 0
        for index in current.indices where region?[index] ?? true {
            histogram[Int(current[index]) - Int(reference[index]) + 255] += 1
            total += 1
        }
        var seen = 0
        for (value, amount) in histogram.enumerated() {
            seen += amount
            if seen * 2 >= total { return value - 255 }
        }
        return 0
    }

    /// Šum obrazu: medián odchylky od posunu jasu. Šipka zabere jen pár procent terče, medián ji nevidí.
    static func noise(_ current: [UInt8], _ reference: [UInt8], offset: Int, region: [Bool]? = nil) -> Int {
        guard current.count == reference.count, !current.isEmpty else { return 0 }
        var histogram = [Int](repeating: 0, count: 256)
        var total = 0
        for index in current.indices where region?[index] ?? true {
            histogram[min(255, abs(Int(current[index]) - Int(reference[index]) - offset))] += 1
            total += 1
        }
        var seen = 0
        for (value, amount) in histogram.enumerated() {
            seen += amount
            if seen * 2 >= total { return value }
        }
        return 0
    }

    /// Práh změny podle šumu: v tmavé hospodě vyšší, v dobrém světle nižší, ať jde vidět i tmavá šipka na černém poli.
    static func threshold(noise: Int) -> Int { min(40, max(16, noise * 4 + 10)) }

    static func changedCount(_ current: [UInt8], _ reference: [UInt8], threshold: UInt8 = 32, region: [Bool]? = nil) -> Int {
        guard current.count == reference.count, region.map({ $0.count == current.count }) ?? true else { return Int.max }
        let offset = shift(current, reference, region: region)
        var count = 0
        for index in current.indices where region?[index] ?? true {
            if abs(Int(current[index]) - Int(reference[index]) - offset) >= Int(threshold) { count += 1 }
        }
        return count
    }

    /// Hroty nových šipek, od největší skvrny. `threshold` nil = podle šumu.
    static func tips(
        current: [UInt8],
        reference: [UInt8],
        width: Int,
        height: Int,
        center: NormPoint,
        threshold: UInt8? = nil,
        minCells: Int = 5,
        maxCells: Int = 180,
        region: [Bool]? = nil,
        vanish: NormPoint? = nil
    ) -> [Tip] {
        guard width > 1, height > 1, current.count == width * height, reference.count == current.count else { return [] }
        guard region.map({ $0.count == current.count }) ?? true else { return [] }
        let offset = shift(current, reference, region: region)
        let limit = threshold.map(Int.init) ?? Self.threshold(noise: noise(current, reference, offset: offset, region: region))
        var changed = Array(repeating: false, count: current.count)
        for index in current.indices where region?[index] ?? true {
            changed[index] = abs(Int(current[index]) - Int(reference[index]) - offset) >= limit
        }
        var seen = Array(repeating: false, count: current.count)
        var found: [Tip] = []
        let bull = SIMD2(center.x * Double(width), center.y * Double(height))
        let target = vanish.map { SIMD2($0.x * Double(width), $0.y * Double(height)) }
        for start in changed.indices where changed[start] && !seen[start] {
            // Tenký dřík se v mřížce může přerušit, proto se spojuje i přes mezeru jedné buňky.
            var stack = [start]
            var cells: [SIMD2<Double>] = []
            seen[start] = true
            var minX = Int.max, maxX = Int.min, minY = Int.max, maxY = Int.min
            while let index = stack.popLast() {
                let x = index % width
                let y = index / width
                cells.append(SIMD2(Double(x) + 0.5, Double(y) + 0.5))
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
                for dy in -2...2 {
                    for dx in -2...2 where dx != 0 || dy != 0 {
                        let nx = x + dx, ny = y + dy
                        guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                        let next = ny * width + nx
                        guard changed[next], !seen[next] else { continue }
                        seen[next] = true
                        stack.append(next)
                    }
                }
            }
            guard (minCells...maxCells).contains(cells.count) else { continue }
            if maxX - minX > width * 2 / 5, maxY - minY > height * 2 / 5 { continue }
            let direction = axis(of: cells, toward: target, bull: bull)
            guard let direction else {
                let centroid = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
                found.append(Tip(x: centroid.x / Double(width), y: centroid.y / Double(height), cells: cells.count))
                continue
            }
            let reach = cells.map { simd_dot($0, direction) }.max() ?? 0
            let front = cells.filter { simd_dot($0, direction) >= reach - 0.75 }
            let tip = front.reduce(SIMD2<Double>.zero, +) / Double(max(front.count, 1))
            found.append(Tip(x: tip.x / Double(width), y: tip.y / Double(height), cells: cells.count))
        }
        return found.sorted { $0.cells > $1.cells }
    }

    /// Směr od letky k hrotu. Šipka trčí kolmo z terče, takže v obraze míří k úběžníku kolmice.
    /// Protáhlá skvrna dá přesnější osu sama, úběžník jen řekne, který konec je hrot.
    static func axis(of cells: [SIMD2<Double>], toward vanish: SIMD2<Double>?, bull: SIMD2<Double>) -> SIMD2<Double>? {
        guard !cells.isEmpty else { return nil }
        let centroid = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
        var prior: SIMD2<Double>?
        if let vanish, simd_length(vanish - centroid) > 2 {
            prior = simd_normalize(vanish - centroid)
        } else if simd_length(bull - centroid) > 1 {
            prior = simd_normalize(bull - centroid)
        }
        var xx = 0.0, xy = 0.0, yy = 0.0
        for cell in cells {
            let d = cell - centroid
            xx += d.x * d.x; xy += d.x * d.y; yy += d.y * d.y
        }
        let n = Double(cells.count)
        xx /= n; xy /= n; yy /= n
        let trace = xx + yy
        let gap = ((xx - yy) * (xx - yy) / 4 + xy * xy).squareRoot()
        let major = trace / 2 + gap
        let minor = max(trace / 2 - gap, 0.05)
        guard major / minor >= 4, cells.count >= 4 else { return prior }
        let angle = 0.5 * atan2(2 * xy, xx - yy)
        var line = SIMD2(cos(angle), sin(angle))
        guard let prior else { return line }
        if simd_dot(line, prior) < 0 { line = -line }
        // Osa výrazně mimo úběžník: skvrna je spíš letka nebo stín, věř úběžníku.
        return simd_dot(line, prior) >= cos(40 * .pi / 180) ? line : prior
    }
}

/// Prázdný terč si vezme až po klidném obrazu. Nová šipka je rozdíl proti němu a musí chvíli držet na místě.
/// Po každé zapsané šipce si vezme nový obraz i s ní, takže další šipka těsně vedle se nesleje s předchozí.
/// Velká změna (ruka, vytahování šipek, člověk před terčem) se nepočítá. Po ní si vezme nový prázdný terč.
/// Všechny body jsou v mřížce jasu (0…1).
struct DartWatch {
    private(set) var phaseIsSettling = true
    private(set) var disturbed = false
    private(set) var known: [NormPoint] = []
    private var reference: [UInt8]?
    private var previous: [UInt8]?
    private var calm = 0
    private var pending: [(point: NormPoint, streak: Int)] = []
    private var latched: NormPoint?
    /// Po zapsané šipce čeká na klidný snímek a vezme ho jako nový základ.
    private var rebaseline = false
    private var suppressed: [(point: NormPoint, life: Int)] = []
    private var gridWidth = 0
    private var gridHeight = 0

    /// Snímků, po které musí hrot držet na místě.
    static let steadyFrames = 4

    /// Nic se neděje: žádná šipka nečeká na potvrzení a terč je volný.
    var isIdle: Bool { !phaseIsSettling && !disturbed && pending.isEmpty && latched == nil && !rebaseline }

    var status: String {
        if disturbed { return "Čekám, až bude terč volný." }
        if phaseIsSettling { return "Drž telefon v klidu. Beru si prázdný terč." }
        return known.isEmpty ? "Házej. Šipka se zapíše sama." : "Čekám na další šipku."
    }

    mutating func reset() { self = DartWatch() }

    mutating func undo(steps: Int) {
        let drop = min(max(0, steps), known.count)
        if drop > 0 { known.removeLast(drop) }
        pending.removeAll()
        latched = nil
        reference = nil
        previous = nil
        calm = 0
        disturbed = false
        rebaseline = false
        phaseIsSettling = true
    }

    mutating func confirm() {
        if let latched {
            known.append(latched)
            rebaseline = true
        }
        pending.removeAll()
        latched = nil
    }

    mutating func reject() {
        if let latched {
            suppressed.append((latched, 8))
            rebaseline = true
        }
        pending.removeAll()
        latched = nil
    }

    mutating func ingest(
        luma: [UInt8],
        width: Int,
        height: Int,
        center: NormPoint,
        region: [Bool]? = nil,
        vanish: NormPoint? = nil,
        accept: (NormPoint) -> Bool
    ) -> NormPoint? {
        guard width > 1, height > 1, luma.count == width * height else { return nil }
        let region = region.flatMap { $0.count == luma.count ? $0 : nil }
        if width != gridWidth || height != gridHeight {
            let kept = known
            self = DartWatch()
            known = kept
            gridWidth = width
            gridHeight = height
        }
        suppressed = suppressed.compactMap { item in
            let life = item.life - 1
            return life > 0 ? (item.point, life) : nil
        }
        let cells = region?.reduce(0) { $1 ? $0 + 1 : $0 } ?? luma.count
        if let previous, previous.count == luma.count {
            calm = DartBlobs.changedCount(luma, previous, threshold: 24, region: region) < max(12, cells / 120) ? calm + 1 : 0
        }
        previous = luma
        guard latched == nil else { return nil }

        guard let reference else {
            phaseIsSettling = true
            if calm >= 3 {
                reference = luma
                phaseIsSettling = false
            }
            return nil
        }
        phaseIsSettling = false

        let moved = DartBlobs.changedCount(luma, reference, threshold: 24, region: region)
        if moved > max(60, cells / 12) {
            disturbed = true
            rebaseline = false
            pending.removeAll()
            return nil
        }
        if disturbed {
            guard calm >= 3 else { return nil }
            self.reference = luma
            disturbed = false
            pending.removeAll()
            return nil
        }
        if rebaseline {
            guard calm >= 2 else { return nil }
            self.reference = luma
            rebaseline = false
            pending.removeAll()
            return nil
        }
        guard known.count < 3 else { return nil }

        // Vždy jen největší nová skvrna: šipky létají po jedné, menší kusy jsou stín nebo šum.
        let tip = DartBlobs.tips(
            current: luma, reference: reference, width: width, height: height, center: center,
            minCells: max(4, cells / 2500), maxCells: max(180, cells / 15), region: region, vanish: vanish
        )
        .map { NormPoint(x: $0.x, y: $0.y) }
        .first { tip in
            accept(tip)
                && !suppressed.contains { Self.distance(tip, $0.point) < 0.02 }
                && !known.contains { Self.distance(tip, $0) < 0.012 }
        }

        var next: [(point: NormPoint, streak: Int)] = []
        var matched = false
        for item in pending {
            if let tip, !matched, Self.distance(tip, item.point) < 0.02 {
                matched = true
                // Hrot se mezi snímky jen lehce chvěje. Průměr drží polohu klidnější.
                let point = NormPoint(x: (item.point.x + tip.x) / 2, y: (item.point.y + tip.y) / 2)
                next.append((point, item.streak + 1))
            } else if item.streak > 1 {
                next.append((item.point, item.streak - 1))
            }
        }
        if let tip, !matched { next.append((tip, 1)) }
        pending = next
        guard let ready = pending.first(where: { $0.streak >= Self.steadyFrames }) else { return nil }
        latched = ready.point
        return ready.point
    }

    private static func distance(_ lhs: NormPoint, _ rhs: NormPoint) -> Double {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}

/// Převod mezi mřížkou jasu (výřez s terčem) a obrazem kamery (0…1).
struct LumaWindow: Equatable {
    var rect: CGRect

    static let full = LumaWindow(rect: CGRect(x: 0, y: 0, width: 1, height: 1))

    func matches(_ other: LumaWindow) -> Bool {
        abs(rect.minX - other.rect.minX) < 1e-6 && abs(rect.minY - other.rect.minY) < 1e-6
            && abs(rect.width - other.rect.width) < 1e-6 && abs(rect.height - other.rect.height) < 1e-6
    }

    func camera(_ grid: NormPoint) -> NormPoint {
        NormPoint(x: rect.minX + grid.x * rect.width, y: rect.minY + grid.y * rect.height)
    }

    func grid(_ camera: NormPoint) -> NormPoint {
        NormPoint(x: (camera.x - rect.minX) / max(rect.width, 1e-9), y: (camera.y - rect.minY) / max(rect.height, 1e-9))
    }

    /// Obdélník kolem terče s okolím v obrazu kamery. `camera` je mapa deska → obraz kamery (0…1).
    static func around(camera: [Double], reach: Double = 1.45) -> LumaWindow? {
        let rim = (0..<48).compactMap { index -> SIMD2<Double>? in
            let angle = Double(index) / 48 * 2 * .pi
            return PlaneFit.project(camera, SIMD2(cos(angle), sin(angle)) * reach)
        }
        guard rim.count == 48 else { return nil }
        let minX = max(0, rim.map(\.x).min()!), maxX = min(1, rim.map(\.x).max()!)
        let minY = max(0, rim.map(\.y).min()!), maxY = min(1, rim.map(\.y).max()!)
        guard maxX - minX > 0.05, maxY - minY > 0.05 else { return nil }
        // Zaokrouhlit, ať drobný posun mapy nemění mřížku.
        let step = 0.01
        let rect = CGRect(
            x: (minX / step).rounded(.down) * step,
            y: (minY / step).rounded(.down) * step,
            width: 0, height: 0
        )
        let maxXr = min(1, (maxX / step).rounded(.up) * step)
        let maxYr = min(1, (maxY / step).rounded(.up) * step)
        return LumaWindow(rect: CGRect(x: rect.minX, y: rect.minY, width: maxXr - rect.minX, height: maxYr - rect.minY))
    }
}

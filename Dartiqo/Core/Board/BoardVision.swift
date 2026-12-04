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

    /// Poloha kamery vůči terči z mapy deska → obraz kamery (0…1). Jednotky desky: poloměr doublu = 1.
    struct Pose {
        /// Sloupce rotace (osa x a y desky, kolmice) a posun v souřadnicích kamery.
        var r1: SIMD3<Double>
        var r2: SIMD3<Double>
        var r3: SIMD3<Double>
        var t: SIMD3<Double>
        var focal: Double
        var sx: Double
        var sy: Double
        /// Pata kamery na rovině terče.
        var foot: SIMD2<Double>
        /// Výška kamery nad terčem (kladně, na straně, kam trčí šipky).
        var height: Double

        /// Bod nad terčem (`height` ve směru ke kameře) v obrazu kamery (0…1).
        func image(_ board: SIMD2<Double>, height h: Double) -> NormPoint? {
            let up = simd_dot(r3, -t) >= 0 ? r3 : -r3
            let point = r1 * board.x + r2 * board.y + up * h + t
            guard point.z > 1e-6 else { return nil }
            return NormPoint(x: focal * point.x / point.z / sx + 0.5, y: focal * point.y / point.z / sy + 0.5)
        }

        /// Kam na desku se promítne bod ve výšce `h` nad `board` (stín ze středu kamery).
        func footprint(_ board: SIMD2<Double>, height h: Double) -> SIMD2<Double> {
            guard height > h + 1e-6 else { return board }
            return board + (board - foot) * (h / (height - h))
        }

        /// Opak `footprint`: z místa na desce, kam se promítl bod ve výšce `h`, bod pod ním.
        func base(ofFootprint footprint: SIMD2<Double>, height h: Double) -> SIMD2<Double> {
            guard height > h + 1e-6 else { return footprint }
            let k = h / (height - h)
            return (footprint + foot * k) / (1 + k)
        }
    }

    static func pose(camera: [Double], aspect: Double, zoom: Double = 1) -> Pose? {
        guard camera.count == 9, aspect > 0 else { return nil }
        let long = max(aspect, 1)
        let sx = aspect / long, sy = 1 / long
        let toCentered = [sx, 0, -0.5 * sx, 0, sy, -0.5 * sy, 0, 0, 1]
        let m = PlaneFit.multiply(toCentered, camera)
        let f = focal * max(1, zoom)
        func column(_ index: Int) -> SIMD3<Double> { SIMD3(m[index] / f, m[3 + index] / f, m[6 + index]) }
        let c0 = column(0), c1 = column(1), c2 = column(2)
        let norm = (simd_length(c0) + simd_length(c1)) / 2
        guard norm > 1e-12 else { return nil }
        var scale = 1 / norm
        if c2.z * scale < 0 { scale = -scale }
        let r1 = c0 * scale, r2 = c1 * scale, t = c2 * scale
        let r3 = simd_normalize(simd_cross(r1, r2))
        // Střed kamery v souřadnicích desky: −Rᵀt.
        let center = SIMD3(-simd_dot(r1, t), -simd_dot(r2, t), -simd_dot(r3, t))
        guard center.x.isFinite, center.y.isFinite, center.z.isFinite, abs(center.z) > 0.2 else { return nil }
        return Pose(r1: r1, r2: r2, r3: r3, t: t, focal: f, sx: sx, sy: sy, foot: SIMD2(center.x, center.y), height: abs(center.z))
    }
}

/// Hledání šipek v rozdílu jasu proti prázdnému terči. Souřadnice jsou v mřížce jasu (0…1), buňky čtvercové.
enum DartBlobs {
    struct Tip: Equatable {
        var x: Double
        var y: Double
        /// Velikost skvrny v buňkách. Větší skvrna je spíš šipka než stín nebo šum.
        var cells = 0
        /// Těžiště celé skvrny (0…1). Mezi snímky drží líp než hrot, podle něj se šipka pozná znovu.
        var centroid: SIMD2<Double>? = nil
        /// Buňky skvrny (index v mřížce).
        var members: [Int] = []
        /// Směr od letky k hrotu (buňky) a jestli ho jednoznačně určil tvar skvrny.
        var axis: SIMD2<Double>? = nil
        var sure = false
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

    static func changedCount(_ current: [UInt8], _ reference: [UInt8], threshold: UInt8 = 32, region: [Bool]? = nil, width: Int? = nil) -> Int {
        guard current.count == reference.count, region.map({ $0.count == current.count }) ?? true else { return Int.max }
        let offset = shift(current, reference, region: region)
        var count = 0
        for index in current.indices where region?[index] ?? true {
            if difference(current, reference, at: index, offset: offset, width: width, loose: true) >= Int(threshold) { count += 1 }
        }
        return count
    }

    /// Změna buňky proti referenci. S `width` se bere rozsah, kam se buňka může dostat posunem o půl buňky
    /// (napůl smíchaná se kterýmkoli sousedem v referenci): chvění kamery na hraně segmentu tak nevypadá jako změna,
    /// tmavý dřík šipky na světlém poli (i u drátu) ano.
    @inline(__always)
    static func difference(_ current: [UInt8], _ reference: [UInt8], at index: Int, offset: Int, width: Int?, loose: Bool = false) -> Int {
        let value = Int(current[index]) - offset
        let own = Int(reference[index])
        guard let width, width > 1, value != own else { return abs(value - own) }
        let height = current.count / width
        let x = index % width, y = index / width
        var low = own, high = own
        for dy in -1...1 {
            let ny = y + dy
            guard ny >= 0, ny < height else { continue }
            for dx in -1...1 where dx != 0 || dy != 0 {
                let nx = x + dx
                guard nx >= 0, nx < width else { continue }
                // Posun nejvýš o půl buňky smíchá buňku se sousedem nejvýš napůl. Volně (klid, ruka) celý soused.
                let neighbour = Int(reference[ny * width + nx])
                let sample = loose ? neighbour : (own + neighbour) / 2
                low = min(low, sample)
                high = max(high, sample)
            }
        }
        return value < low ? low - value : value > high ? value - high : 0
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
        vanish: NormPoint? = nil,
        tolerant: Bool = false,
        toward: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil,
        hiddenTip: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil
    ) -> [Tip] {
        guard width > 1, height > 1, current.count == width * height, reference.count == current.count else { return [] }
        guard region.map({ $0.count == current.count }) ?? true else { return [] }
        let offset = shift(current, reference, region: region)
        let limit = threshold.map(Int.init) ?? Self.threshold(noise: noise(current, reference, offset: offset, region: region))
        var changed = Array(repeating: false, count: current.count)
        for index in current.indices where region?[index] ?? true {
            changed[index] = difference(current, reference, at: index, offset: offset, width: tolerant ? width : nil) >= limit
        }
        var seen = Array(repeating: false, count: current.count)
        var found: [Tip] = []
        let bull = SIMD2(center.x * Double(width), center.y * Double(height))
        let target = vanish.map { SIMD2($0.x * Double(width), $0.y * Double(height)) }
        // Malé kousky změny: hrot, který se od dříku oddělil tam, kde dřík přes hranu pole ztratí kontrast.
        var pieces: [[SIMD2<Double>]] = []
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
            guard cells.count >= 2, cells.count <= maxCells else { continue }
            if maxX - minX > width * 2 / 5, maxY - minY > height * 2 / 5 { continue }
            pieces.append(cells)
        }
        pieces.sort { $0.count > $1.count }
        for primary in pieces.indices where pieces[primary].count >= minCells {
            var cells = pieces[primary]
            pieces[primary] = []
            let decided = orientation(of: cells, toward: target, bull: bull, prior: toward)
            let direction = decided?.direction
            if let direction {
                // Kousky ležící v ose šipky před jejím koncem patří k ní (do 12 buněk dopředu, 2,5 buňky do strany).
                let normal = SIMD2(-direction.y, direction.x)
                let base = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
                var reach = cells.map { simd_dot($0, direction) }.max() ?? 0
                var grew = true
                while grew {
                    grew = false
                    for (index, piece) in pieces.enumerated() where !piece.isEmpty {
                        let along = piece.map { simd_dot($0, direction) }
                        let side = piece.map { abs(simd_dot($0 - base, normal)) }
                        guard (side.max() ?? .infinity) <= 2.5, let near = along.min(), near > reach - 1, near - reach <= 12 else { continue }
                        cells += piece
                        reach = max(reach, along.max() ?? reach)
                        pieces[index] = []
                        grew = true
                    }
                }
            }
            guard let direction else {
                let centroid = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
                found.append(Tip(x: centroid.x / Double(width), y: centroid.y / Double(height), cells: cells.count))
                continue
            }
            let reach = cells.map { simd_dot($0, direction) }.max() ?? 0
            let front = cells.filter { simd_dot($0, direction) >= reach - 0.75 }
            var tip = front.reduce(SIMD2<Double>.zero, +) / Double(max(front.count, 1))
            let strong = tip
            if tolerant {
                // Hrot je tenký a nad kroužkem nebo u drátu má slabý kontrast. Jde se dál po ose, dokud je vidět
                // aspoň slabá změna (nejvýš 12 buněk, mezera nejvýš jeden krok).
                let weak = max(6, limit * 2 / 5)
                let normal = SIMD2(-direction.y, direction.x)
                var probe = tip
                var misses = 0
                var previousHit = true
                for _ in 0..<24 {
                    probe += direction * 0.5
                    var seenChange = false
                    for side in [-1.0, 0, 1.0] {
                        let point = probe + normal * side
                        let x = Int(point.x), y = Int(point.y)
                        guard x >= 0, y >= 0, x < width, y < height else { continue }
                        let index = y * width + x
                        guard region?[index] ?? true else { continue }
                        if difference(current, reference, at: index, offset: offset, width: width) >= weak { seenChange = true; break }
                    }
                    // Za mezerou platí změna, až když drží aspoň dva kroky po sobě (osamělá buňka je šum na hraně).
                    if seenChange {
                        if previousHit || misses == 0 { tip = probe }
                        previousHit = true
                        misses = 0
                    } else {
                        previousHit = false
                        misses += 1
                        if misses > 1 { break }
                    }
                }
            }
            // Tenký lesklý hrot kamera často nevidí: konec skvrny je pak začátek těla šipky nad deskou.
            // Kde by pod ním byl hrot, plyne z polohy kamery. Platí, jen když se po ose dál nic slabého nenašlo.
            if let base = hiddenTip?(strong) {
                let shadow = strong - base
                let length = simd_length(shadow)
                if length > 0.75 {
                    // Hrot je tenký (asi buňka), tělo široké (asi tři). Jak dlouhý tenký konec skvrna má?
                    let normal = SIMD2(-direction.y, direction.x)
                    var thin = 0.0
                    var slice = reach
                    while slice > reach - length * 1.5 {
                        let across = cells.filter { (slice - 1..<slice + 0.01).contains(simd_dot($0, direction)) }.map { simd_dot($0, normal) }
                        guard let low = across.min(), let high = across.max() else { thin += 0.5; slice -= 0.5; continue }
                        guard high - low <= 1.6 else { break }
                        thin += 0.5
                        slice -= 0.5
                    }
                    let beyond = max(0, simd_dot(tip - strong, -shadow / length))
                    if thin + beyond < length * 0.5 { tip = base }
                }
            }
            let centroid = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
            found.append(Tip(
                x: tip.x / Double(width), y: tip.y / Double(height), cells: cells.count,
                centroid: SIMD2(centroid.x / Double(width), centroid.y / Double(height)),
                members: cells.map { Int($0.y) * width + Int($0.x) },
                axis: direction, sure: decided?.sure ?? false
            ))
        }
        return found.sorted { $0.cells > $1.cells }
    }

    /// Směr od letky k hrotu. Šipka trčí kolmo z terče, takže v obraze míří k úběžníku kolmice.
    /// Protáhlá skvrna dá přesnější osu sama, úběžník jen řekne, který konec je hrot.
    static func axis(
        of cells: [SIMD2<Double>], toward vanish: SIMD2<Double>?, bull: SIMD2<Double>,
        prior direction: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil
    ) -> SIMD2<Double>? {
        orientation(of: cells, toward: vanish, bull: bull, prior: direction)?.direction
    }

    /// Směr k hrotu a jestli ho jednoznačně určil tvar skvrny (široká letka proti úzkému tělu).
    static func orientation(
        of cells: [SIMD2<Double>], toward vanish: SIMD2<Double>?, bull: SIMD2<Double>,
        prior direction: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil
    ) -> (direction: SIMD2<Double>, sure: Bool)? {
        guard !cells.isEmpty else { return nil }
        let centroid = cells.reduce(SIMD2<Double>.zero, +) / Double(cells.count)
        var prior: SIMD2<Double>?
        if let hint = direction?(centroid), simd_length(hint) > 1e-9 {
            prior = simd_normalize(hint)
        } else if let vanish, simd_length(vanish - centroid) > 2 {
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
        guard major / minor >= 2.5, cells.count >= 4 else { return prior.map { ($0, false) } }
        let angle = 0.5 * atan2(2 * xy, xx - yy)
        let line = SIMD2(cos(angle), sin(angle))
        // Který konec je hrot: letka je široká, tělo a hrot úzké. Šipky v terči visí šikmo a kamera bývá skoro
        // čelně, takže směr k úběžníku sám nestačí; tvar skvrny ano.
        let normal = SIMD2(-line.y, line.x)
        let along = cells.map { simd_dot($0 - centroid, line) }
        if let low = along.min(), let high = along.max(), high - low >= 4 {
            let length = high - low
            func width(_ keep: (Double) -> Bool) -> Double {
                let across = zip(cells, along).filter { keep($0.1) }.map { simd_dot($0.0 - centroid, normal) }
                guard let a = across.min(), let b = across.max() else { return 0 }
                return b - a + 1
            }
            let lowWidth = width { $0 <= low + length * 0.3 }
            let highWidth = width { $0 >= high - length * 0.3 }
            // Jen jednoznačný rozdíl: šipky těsně u sebe se slijí a skvrna je pak široká na obou koncích.
            if lowWidth > highWidth * 1.7 { return (line, true) }
            if highWidth > lowWidth * 1.7 { return (-line, true) }
        }
        guard let prior else { return (line, false) }
        return (simd_dot(line, prior) < 0 ? -line : line, false)
    }
}

/// Prázdný terč si vezme až po klidném obrazu. Nová šipka je rozdíl proti němu a musí chvíli držet na místě.
/// Po každé zapsané šipce si vezme nový obraz i s ní, takže další šipka těsně vedle se nesleje s předchozí.
/// Velká změna (ruka, vytahování šipek, člověk před terčem) se nepočítá. Po ní se vrátí k prázdnému terči
/// ze začátku kola, pokud se od něj terč liší jen šipkami: šipka, kterou kamera přehlédla, se tak zapíše,
/// jakmile hráč ostatní vytáhne. Jinak si vezme nový prázdný terč.
/// Prázdný terč si drží i ve chvíli, kdy hráč na řadě není (`watching` false), takže je na jeho první šipku připravený.
/// Všechny body jsou v mřížce jasu (0…1).
struct DartWatch {
    private(set) var phaseIsSettling = true
    private(set) var disturbed = false
    private(set) var known: [NormPoint] = []
    /// Odhad hrotu z tvaru skvrny u každé zapsané šipky, po jednom na šipku v `known`. Podle něj se pozná
    /// skvrna, která už zapsaná je. Skutečný hrot (`known`) může ležet jinde: z boku je šipka v obraze dlouhá.
    private var shapes: [NormPoint] = []
    private var reference: [UInt8]?
    /// Pořadové číslo prázdného terče. Změní se pokaždé, když se vezme nový. Podle něj si kamera drží
    /// k prázdnému terči i barevný obraz pro síť.
    private(set) var referenceSerial = 0
    /// Mapa terče, se kterou byl prázdný terč vzatý.
    private var referenceMap: [Double]?
    private var previous: [UInt8]?
    private var calm = 0
    /// Kandidát na novou šipku: těžiště skvrny (pozná ji v dalším snímku), hroty ze snímků a kolikrát po sobě držela.
    private var pending: [(point: NormPoint, streak: Int, tips: [NormPoint], members: [Int])] = []
    /// Buňky zapsaných šipek (rozšířené o okolí), po jedné na šipku v `known`. Pohnutá letka nebo dřík
    /// staré šipky se v nich objeví znovu a nesmí se zapsat jako nová šipka.
    private var footprints: [Set<Int>] = []
    /// Stopy šipek z minulého kola, dokud je nikdo nevytáhl. Do kola se už nepočítají, v terči ale zůstávají:
    /// letka, která se ještě dohoupává, nebo šipka vytažená bez velkého pohybu v obraze není nová šipka.
    private var leftovers: [Set<Int>] = []
    /// Prázdný terč ze začátku kola, než do něj přibyla první šipka. Po vytahování šipek se terč porovná
    /// s ním: šipka, kterou kamera přehlédla (dopadla, když se zrovna bral nový terč), je proti němu vidět.
    private var clean: (luma: [UInt8], map: [Double]?, serial: Int)?
    /// Buňky skvrny šipky, která čeká na zápis.
    private(set) var latchedMembers: [Int] = []
    /// Směr od letky k hrotu u poslední zapsané šipky, když ho jistě určil tvar (buňky mřížky). Podle něj se učí, jak šipky visí.
    private(set) var latchedAxis: SIMD2<Double>?
    /// Hrot šipky, která čeká na zápis (odhad z tvaru skvrny).
    private(set) var latched: NormPoint?
    /// Po zapsané šipce čeká na klidný snímek a vezme ho jako nový základ.
    private var rebaseline = false
    private var suppressed: [(point: NormPoint, life: Int)] = []
    private var gridWidth = 0
    private var gridHeight = 0

    /// Snímků, po které musí hrot držet na místě.
    static let steadyFrames = 4
    /// Snímků klidu, po kterých se změněný obraz vezme jako nový prázdný terč.
    static let settleFrames = 5
    /// Snímků klidu po zapsané šipce, než se vezme nový prázdný terč.
    static let settleAfterDart = 3
    /// Posun mapy (v obrazu kamery 0…1), po kterém se bere nový prázdný terč.
    static let mapShift = 0.004

    /// Nic se neděje: žádná šipka nečeká na potvrzení a terč je volný.
    var isIdle: Bool { !phaseIsSettling && !disturbed && pending.isEmpty && latched == nil && !rebaseline }

    /// Žádná šipka zrovna nečeká na zápis, mapu terče jde posunout.
    var isHoldingDart: Bool { !pending.isEmpty || latched != nil }

    var status: String {
        if disturbed { return "Čekám, až bude terč volný." }
        if phaseIsSettling { return "Drž telefon v klidu. Beru si prázdný terč." }
        return known.isEmpty ? "Házej. Šipka se zapíše sama." : "Čekám na další šipku."
    }

    mutating func reset() {
        let serial = referenceSerial
        self = DartWatch()
        referenceSerial = serial + 1
    }

    /// Vezme snímek jako nový prázdný terč.
    private mutating func adopt(_ luma: [UInt8], map: [Double]?) {
        reference = luma
        referenceMap = map
        referenceSerial += 1
        if known.isEmpty && latched == nil { clean = (luma, map, referenceSerial) }
    }

    /// Před terčem někdo byl a teď je klid. Liší-li se terč od prázdného terče ze začátku kola jen pár
    /// šipkami, platí zase ten: zapsané šipky poznají jejich stopy, vytažené v něm nejsou a šipka, kterou
    /// kamera přehlédla, se objeví jako nová. Jinak (jiné světlo, posunutá kamera) se vezme nový prázdný terč.
    private mutating func settle(_ luma: [UInt8], map: [Double]?, region: [Bool]?, width: Int?, limit: Int) {
        pending.removeAll()
        if !known.isEmpty, let clean, clean.luma.count == luma.count,
           clean.map == nil || map == nil || BoardRefiner.drift(from: clean.map!, to: map!) <= Self.mapShift,
           DartBlobs.changedCount(luma, clean.luma, threshold: 24, region: region, width: width) <= limit {
            reference = clean.luma
            referenceMap = clean.map
            referenceSerial = clean.serial
            return
        }
        adopt(luma, map: map)
        // Před terčem někdo byl, nejspíš šipky vytahoval: jejich stopy už neplatí.
        leftovers = []
    }

    mutating func undo(steps: Int) {
        let drop = min(max(0, steps), known.count)
        if drop > 0 {
            known.removeLast(drop)
            shapes.removeLast(min(drop, shapes.count))
            // Vrácená šipka v terči nejspíš zůstává: proti prázdnému terči kola se nesmí zapsat znovu.
            let removed = footprints.suffix(min(drop, footprints.count)).filter { !$0.isEmpty }
            leftovers = Array((leftovers + removed).suffix(9))
            footprints.removeLast(min(drop, footprints.count))
        }
        pending.removeAll()
        latched = nil
        reference = nil
        referenceSerial += 1
        previous = nil
        calm = 0
        disturbed = false
        rebaseline = false
        phaseIsSettling = true
    }

    /// Kolo skončilo. Jeho šipky se do dalšího nepočítají a prázdný terč se vezme znovu i s nimi, takže další
    /// kolo začíná s čistým terčem, i když v něm ještě vězí. Jejich stopy platí, dokud je někdo nevytáhne.
    mutating func endVisit() {
        // Kamera v tomhle kole nic nezapsala: prázdný terč pořád platí. Brát ho znovu by jen spolklo šipku,
        // kterou hráč hodil o chvilku dřív, než přišel na řadu.
        guard !known.isEmpty || latched != nil else {
            pending.removeAll()
            return
        }
        undo(steps: known.count)
    }

    /// Zapíše čekající šipku. `tip` je přesnější poloha hrotu, když ji našla síť; jinak platí odhad z tvaru.
    mutating func confirm(at tip: NormPoint? = nil) {
        if let latched {
            known.append(tip ?? latched)
            shapes.append(latched)
            footprints.append(Self.dilate(latchedMembers, width: gridWidth, height: gridHeight, by: 2))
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

    /// Zapíše šipku, kterou kamera nezaznamenala a hráč ji přidal sám. `tip` je její hrot.
    mutating func add(at tip: NormPoint) {
        known.append(tip)
        shapes.append(tip)
        footprints.append([])
        rebase()
    }

    /// Co je v terči teď, už je zapsané (hráč hod zadal sám): vezme si nový prázdný terč, jakmile je obraz
    /// v klidu, ať se totéž nezapíše podruhé.
    mutating func rebase() {
        pending.removeAll()
        latched = nil
        rebaseline = true
    }

    mutating func ingest(
        luma: [UInt8],
        width: Int,
        height: Int,
        center: NormPoint,
        region: [Bool]? = nil,
        vanish: NormPoint? = nil,
        tolerant: Bool = false,
        toward: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil,
        hiddenTip: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil,
        map: [Double]? = nil,
        watching: Bool = true,
        accept: (NormPoint) -> Bool
    ) -> NormPoint? {
        guard width > 1, height > 1, luma.count == width * height else { return nil }
        // Kamera se pohnula: šipky, které už v terči jsou, trčí nad deskou a v mřížce terče se posunou.
        // Starý prázdný terč by je ukázal jako nové, takže si vezme nový.
        if let map, let referenceMap, reference != nil, latched == nil,
           BoardRefiner.drift(from: referenceMap, to: map) > Self.mapShift {
            rebaseline = true
            pending.removeAll()
            // Šipky v terči trčí nad deskou: po posunu kamery leží v mřížce jinde, staré stopy neplatí.
            footprints = known.map { _ in [] }
            leftovers = []
            clean = nil
        }
        let region = region.flatMap { $0.count == luma.count ? $0 : nil }
        if width != gridWidth || height != gridHeight {
            // Jiná mřížka: staré stopy (i ty z minulého kola) v ní neplatí.
            let kept = known, keptShapes = shapes, serial = referenceSerial
            self = DartWatch()
            known = kept
            shapes = keptShapes
            footprints = kept.map { _ in [] }
            referenceSerial = serial + 1
            gridWidth = width
            gridHeight = height
        }
        suppressed = suppressed.compactMap { item in
            let life = item.life - 1
            return life > 0 ? (item.point, life) : nil
        }
        let cells = region?.reduce(0) { $1 ? $0 + 1 : $0 } ?? luma.count
        if let previous, previous.count == luma.count {
            calm = DartBlobs.changedCount(luma, previous, threshold: 24, region: region, width: tolerant ? width : nil) < max(12, cells / 120) ? calm + 1 : 0
        }
        previous = luma
        guard latched == nil else { return nil }

        guard let reference else {
            phaseIsSettling = true
            if calm >= 3 {
                adopt(luma, map: map)
                phaseIsSettling = false
            }
            return nil
        }
        phaseIsSettling = false

        let moved = DartBlobs.changedCount(luma, reference, threshold: 24, region: region, width: tolerant ? width : nil)
        if moved > max(60, cells / 12) {
            // Obraz je jiný než prázdný terč, ale už chvíli stojí: posunutý terč nebo kamera, ne ruka.
            // Bez toho by hlídání čekalo na „volný terč“ navždy.
            if calm >= Self.settleFrames {
                settle(luma, map: map, region: region, width: tolerant ? width : nil, limit: max(60, cells / 12))
                disturbed = false
                rebaseline = false
                return nil
            }
            disturbed = true
            rebaseline = false
            pending.removeAll()
            return nil
        }
        if disturbed {
            guard calm >= 3 else { return nil }
            settle(luma, map: map, region: region, width: tolerant ? width : nil, limit: max(60, cells / 12))
            disturbed = false
            rebaseline = false
            return nil
        }
        if rebaseline {
            // Letka po dopadu ještě chvíli dokmitává. Prázdný terč až po klidu, jinak by se kmit zapsal jako šipka.
            guard calm >= Self.settleAfterDart else { return nil }
            adopt(luma, map: map)
            rebaseline = false
            pending.removeAll()
            return nil
        }
        // Hráč není na řadě: prázdný terč se drží dál, šipky se nehledají. Šipka hozená dřív v terči zůstane
        // jako rozdíl proti prázdnému terči a zapíše se, jakmile se hlídat začne.
        guard watching else {
            pending.removeAll()
            return nil
        }
        guard known.count < 3 else { return nil }

        // Vždy jen největší nová skvrna: šipky létají po jedné, menší kusy jsou stín nebo šum.
        let tip = DartBlobs.tips(
            current: luma, reference: reference, width: width, height: height, center: center,
            minCells: max(4, cells / 2500), maxCells: max(180, cells / 15), region: region, vanish: vanish,
            tolerant: tolerant, toward: toward, hiddenTip: hiddenTip
        )
        .first { found in
            let tip = NormPoint(x: found.x, y: found.y)
            return accept(tip)
                && !suppressed.contains { Self.distance(tip, $0.point) < 0.02 }
                && !shapes.contains { Self.distance(tip, $0) < 0.012 }
                && !restsOnScoredDart(found.members)
        }
        let anchor = tip.map { found in found.centroid.map { NormPoint(x: $0.x, y: $0.y) } ?? NormPoint(x: found.x, y: found.y) }

        var next: [(point: NormPoint, streak: Int, tips: [NormPoint], members: [Int])] = []
        var matched = false
        for item in pending {
            if let tip, let anchor, !matched, Self.distance(anchor, item.point) < 0.02 {
                matched = true
                let point = NormPoint(x: (item.point.x + anchor.x) / 2, y: (item.point.y + anchor.y) / 2)
                next.append((point, item.streak + 1, item.tips + [NormPoint(x: tip.x, y: tip.y)], tip.members))
            } else if item.streak > 1 {
                next.append((item.point, item.streak - 1, item.tips, item.members))
            }
        }
        if let tip, let anchor, !matched { next.append((anchor, 1, [NormPoint(x: tip.x, y: tip.y)], tip.members)) }
        pending = next
        guard let ready = pending.first(where: { $0.streak >= Self.steadyFrames }) else { return nil }
        // Hrot ze všech snímků: medián, ať jeden ujetý snímek polohu nerozhodí.
        let xs = ready.tips.map(\.x).sorted(), ys = ready.tips.map(\.y).sorted()
        let point = NormPoint(x: xs[xs.count / 2], y: ys[ys.count / 2])
        latched = point
        latchedMembers = ready.members
        latchedAxis = tip?.sure == true ? tip?.axis : nil
        return point
    }

    private static func distance(_ lhs: NormPoint, _ rhs: NormPoint) -> Double {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }

    /// Skvrna leží většinou na místě už zapsané šipky: pohnutá letka nebo dřík, ne nová šipka.
    /// Nová šipka těsně vedle staré má vlastní hrot a tělo mimo její stopu.
    private func restsOnScoredDart(_ members: [Int]) -> Bool {
        let prints = footprints + leftovers
        guard !members.isEmpty, prints.contains(where: { !$0.isEmpty }) else { return false }
        let inside = members.filter { cell in prints.contains { $0.contains(cell) } }.count
        return Double(inside) >= Double(members.count) * 0.85
    }

    private static func dilate(_ cells: [Int], width: Int, height: Int, by radius: Int) -> Set<Int> {
        guard width > 0, height > 0 else { return [] }
        var result = Set<Int>()
        for cell in cells {
            let x = cell % width, y = cell / width
            for dy in -radius...radius {
                for dx in -radius...radius {
                    let nx = x + dx, ny = y + dy
                    guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                    result.insert(ny * width + nx)
                }
            }
        }
        return result
    }
}

/// Mřížka jasu v souřadnicích terče: čtverec ±`reach` poloměrů kolem bullu, `size` × `size` buněk
/// (asi 2,3 mm na buňku). Body v ní jsou 0…1, vlevo nahoře.
nonisolated enum BoardGrid {
    static let size = 200
    static let reach = 1.35
    /// Šipka do této vzdálenosti od středu (v poloměrech doublu) se hlídá; za doublem se zapíše jako mimo.
    static let watched = 1.3

    static func board(_ grid: NormPoint) -> SIMD2<Double> {
        SIMD2((grid.x * 2 - 1) * reach, (grid.y * 2 - 1) * reach)
    }

    static func grid(_ board: SIMD2<Double>) -> NormPoint {
        NormPoint(x: (board.x / reach + 1) / 2, y: (board.y / reach + 1) / 2)
    }

    /// Buňky, které leží na terči nebo kousek za ním. Pohyb mimo terč se nesleduje.
    static let mask: [Bool] = (0..<(size * size)).map { index in
        let point = board(NormPoint(x: (Double(index % size) + 0.5) / Double(size), y: (Double(index / size) + 0.5) / Double(size)))
        return simd_length(point) <= watched + 0.05
    }

    /// Jas v mřížce terče z obrazu `width` × `height` pixelů: přes mapu deska → obraz (0…1), průměr ze čtyř bodů v buňce (bilineárně).
    static func sample(width: Int, height: Int, camera: [Double], luma: (Int, Int) -> UInt8) -> [UInt8] {
        let m = PlaneFit.multiply([Double(width), 0, 0, 0, Double(height), 0, 0, 0, 1], camera)
        let cell = 2 * reach / Double(size)
        let taps = [-0.25, 0.25]
        var samples = [UInt8](repeating: 0, count: size * size)
        for row in 0..<size {
            let by = -reach + (Double(row) + 0.5) * cell
            for column in 0..<size {
                let bx = -reach + (Double(column) + 0.5) * cell
                var sum = 0
                var count = 0
                for ty in taps {
                    for tx in taps {
                        let x = bx + tx * cell, y = by + ty * cell
                        let w = m[6] * x + m[7] * y + m[8]
                        guard abs(w) > 1e-9 else { continue }
                        let px = (m[0] * x + m[1] * y + m[2]) / w
                        let py = (m[3] * x + m[4] * y + m[5]) / w
                        // Bilineárně mezi pixely: hrana segmentu se při chvění o zlomek pixelu mění plynule, ne skokem.
                        let fx = px - 0.5, fy = py - 0.5
                        guard fx >= 0, fy >= 0, fx < Double(width - 1), fy < Double(height - 1) else { continue }
                        let x0 = Int(fx), y0 = Int(fy)
                        let ax = fx - Double(x0), ay = fy - Double(y0)
                        let top = Double(luma(x0, y0)) * (1 - ax) + Double(luma(x0 + 1, y0)) * ax
                        let bottom = Double(luma(x0, y0 + 1)) * (1 - ax) + Double(luma(x0 + 1, y0 + 1)) * ax
                        sum += Int((top * (1 - ay) + bottom * ay) * 16)
                        count += 16
                    }
                }
                samples[row * size + column] = count > 0 ? UInt8(sum / count) : 0
            }
        }
        return samples
    }

    /// Výška začátku těla šipky nad deskou (poloměry doublu): hrot asi 32 mm, z toho asi 12 mm v terči, double 170 mm.
    static let barrelHeight = 0.12

    /// Z konce skvrny (buňky mřížky), který je začátkem těla šipky nad deskou, bod na desce pod ním (buňky).
    static func hiddenTip(camera: [Double], aspect: Double, zoom: Double) -> ((SIMD2<Double>) -> SIMD2<Double>?)? {
        guard let pose = DartAxis.pose(camera: camera, aspect: aspect, zoom: zoom) else { return nil }
        let scale = Double(size)
        return { cell in
            let seen = board(NormPoint(x: cell.x / scale, y: cell.y / scale))
            let under = grid(pose.base(ofFootprint: seen, height: barrelHeight))
            return SIMD2(under.x * scale, under.y * scale)
        }
    }

    /// Jak šipka v terči obvykle visí: odklon od kolmice směrem dolů (letka výš než hrot). Učí se ze zapsaných šipek.
    static let defaultDroop = 20.0 * .pi / 180

    /// Odklon šipky, se kterým se promítnutý směr od letky k hrotu v buňce `cell` nejvíc shoduje se změřeným `axis`.
    static func droop(fitting axis: SIMD2<Double>, at cell: SIMD2<Double>, camera: [Double], aspect: Double, zoom: Double) -> Double? {
        guard simd_length(axis) > 1e-9 else { return nil }
        let measured = simd_normalize(axis)
        var best: (angle: Double, score: Double)?
        for degrees in stride(from: -10.0, through: 60.0, by: 2.5) {
            let angle = degrees * .pi / 180
            guard let predicted = towardTip(camera: camera, aspect: aspect, zoom: zoom, droop: angle)?(cell),
                  simd_length(predicted) > 1e-9 else { continue }
            let score = simd_dot(simd_normalize(predicted), measured)
            if best == nil || score > best!.score { best = (angle, score) }
        }
        guard let best, best.score > cos(25 * .pi / 180) else { return nil }
        return best.angle
    }

    /// Směr k hrotu v mřížce (buňky) z polohy kamery: kam se promítne šipka, která trčí z místa na desce ven
    /// a visí letkou nahoru. Platí pro kameru čelně (šipka v obraze míří hlavně dolů) i šikmo (k úběžníku).
    static func towardTip(camera: [Double], aspect: Double, zoom: Double, droop: Double = defaultDroop) -> ((SIMD2<Double>) -> SIMD2<Double>?)? {
        guard let pose = DartAxis.pose(camera: camera, aspect: aspect, zoom: zoom), let inverse = PlaneFit.invert(camera) else {
            return towardTip(camera: camera, vanish: DartAxis.vanishingPoint(camera: camera, aspect: aspect, zoom: zoom))
        }
        let scale = Double(size)
        let length = 0.6
        return { cell in
            let start = board(NormPoint(x: cell.x / scale, y: cell.y / scale))
            guard let seen = PlaneFit.project(camera, start),
                  let above = PlaneFit.project(inverse, SIMD2(seen.x, seen.y - 0.01)) else { return nil }
            // Směr „nahoru v obraze“ na rovině terče.
            let up = above - start
            guard simd_length(up) > 1e-9 else { return nil }
            let lean = simd_normalize(up) * sin(droop) * length
            guard let flight = pose.image(start + lean, height: cos(droop) * length),
                  let shadow = PlaneFit.project(inverse, SIMD2(flight.x, flight.y)) else { return nil }
            let away = grid(shadow)
            // Od letky k hrotu.
            return cell - SIMD2(away.x * scale, away.y * scale)
        }
    }

    /// Směr k hrotu v mřížce (buňky) pro skvrnu v buňce `cell`: k úběžníku kolmice na terč, přepočtený z kamery.
    static func towardTip(camera: [Double], vanish: NormPoint?) -> ((SIMD2<Double>) -> SIMD2<Double>?)? {
        guard let inverse = PlaneFit.invert(camera) else { return nil }
        let target = vanish.map { SIMD2($0.x, $0.y) }
        let scale = Double(size)
        return { cell in
            let start = board(NormPoint(x: cell.x / scale, y: cell.y / scale))
            guard let seen = PlaneFit.project(camera, start) else { return nil }
            // Kamera skoro čelně: úběžník je daleko (nebo žádný) a jeho směr nic neříká. Šipka dopadá shora,
            // letka je výš než hrot, takže hrot je dole v obraze.
            var delta = SIMD2<Double>(0, 1)
            if let target, simd_length(target - seen) <= 1.5 { delta = target - seen }
            guard simd_length(delta) > 1e-6 else { return nil }
            guard let next = PlaneFit.project(inverse, seen + simd_normalize(delta) * 0.005) else { return nil }
            let end = grid(next)
            return SIMD2(end.x * scale, end.y * scale) - cell
        }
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

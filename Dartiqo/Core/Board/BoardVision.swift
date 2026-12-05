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
        /// Buňky slabé změny před koncem skvrny, po kterých se došlo až k hrotu. Patří k šipce, i když ve skvrně nejsou.
        var trail: [Int] = []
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

    /// Meze, ve kterých se buňka prázdného terče smí ukázat i beze změny: nejtmavší a nejsvětlejší z ní
    /// a jejích osmi sousedů. Bez `tolerant` jen buňka sama. Počítají se jednou na prázdný terč, ne na snímek.
    static func bounds(of reference: [UInt8], width: Int, height: Int, tolerant: Bool) -> (low: [UInt8], high: [UInt8]) {
        guard tolerant, width > 1, height > 1, reference.count == width * height else { return (reference, reference) }
        let count = reference.count
        var rowLow = [UInt8](repeating: 0, count: count)
        var rowHigh = [UInt8](repeating: 0, count: count)
        var low = [UInt8](repeating: 0, count: count)
        var high = [UInt8](repeating: 0, count: count)
        reference.withUnsafeBufferPointer { source in
            rowLow.withUnsafeMutableBufferPointer { lowRows in
                rowHigh.withUnsafeMutableBufferPointer { highRows in
                    guard let r = source.baseAddress, let l = lowRows.baseAddress, let h = highRows.baseAddress else { return }
                    // Nejdřív po řádcích…
                    var index = 0
                    var y = 0
                    while y < height {
                        var x = 0
                        while x < width {
                            var least = r[index], most = r[index]
                            if x > 0 {
                                let value = r[index - 1]
                                if value < least { least = value }
                                if value > most { most = value }
                            }
                            if x < width - 1 {
                                let value = r[index + 1]
                                if value < least { least = value }
                                if value > most { most = value }
                            }
                            l[index] = least
                            h[index] = most
                            index += 1
                            x += 1
                        }
                        y += 1
                    }
                }
            }
        }
        rowLow.withUnsafeBufferPointer { lowRows in
            rowHigh.withUnsafeBufferPointer { highRows in
                low.withUnsafeMutableBufferPointer { lowOut in
                    high.withUnsafeMutableBufferPointer { highOut in
                        guard let l = lowRows.baseAddress, let h = highRows.baseAddress,
                              let lo = lowOut.baseAddress, let hi = highOut.baseAddress else { return }
                        // …pak po sloupcích.
                        var index = 0
                        var y = 0
                        while y < height {
                            var x = 0
                            while x < width {
                                var least = l[index], most = h[index]
                                if y > 0 {
                                    if l[index - width] < least { least = l[index - width] }
                                    if h[index - width] > most { most = h[index - width] }
                                }
                                if y < height - 1 {
                                    if l[index + width] < least { least = l[index + width] }
                                    if h[index + width] > most { most = h[index + width] }
                                }
                                lo[index] = least
                                hi[index] = most
                                index += 1
                                x += 1
                            }
                            y += 1
                        }
                    }
                }
            }
        }
        return (low, high)
    }

    /// Co jeden snímek říká proti prázdnému terči.
    struct Scan {
        /// Typický posun jasu proti prázdnému terči (změna světla).
        var offset = 0
        /// Práh změny podle šumu snímku.
        var limit = 16
        /// Kolik buněk se hlídá.
        var total = 0
        /// Buněk, které se liší i s volnou tolerancí: ruka, člověk před terčem, posunutý terč.
        var moved = 0
        /// Kolik se toho změnilo od minulého snímku. Nula, když minulý snímek není.
        var motion = 0
        /// Buňky se změnou nad prahem `limit`, které se liší už druhý snímek po sobě (vzestupně): z nich se
        /// skládají skvrny šipek. Hrana pole, která při chvění kamery jen problikne, mezi ně nepatří.
        var cells: [Int] = []
        /// Buňky se změnou nad prahem, které se liší teprve v tomto snímku: probliknutí, nebo šipka, která
        /// právě dopadla.
        var fresh: [Int] = []
    }

    /// Změna buňky, od které se jí všímá: nejnižší práh, jaký `threshold(noise:)` dává.
    static let faintest = 16
    /// Změna buňky, od které jde o velký pohyb (volná tolerance).
    static let coarse = 24

    /// Porovná snímek s prázdným terčem jedním průchodem. Dělá totéž co `shift`, `noise`, `changedCount`
    /// a `difference` dohromady, jen nad mezemi spočítanými předem (`bounds`) a bez volání po buňkách:
    /// běží na každém snímku, takže na jeho ceně stojí, kolik snímků za vteřinu kamera stihne.
    ///
    /// `flags` si mezi snímky drží, které buňky se lišily s volnou tolerancí. Pohyb (`motion`) je, když se
    /// taková buňka objeví nebo zmizí, nebo když se uvnitř změněné oblasti dál mění jas. Chvění kamery
    /// na hranách polí pohyb není: ty buňky jsou v tolerancích.
    ///
    /// `ages` drží, kolik snímků po sobě se buňka liší přísně. Šipka se liší v každém snímku, hrana pole
    /// při chvění jen občas: do `cells` jde buňka až s druhým snímkem.
    static func scan(
        current: [UInt8], reference: [UInt8], low: [UInt8], high: [UInt8],
        previous: [UInt8]?, flags: inout [UInt8], ages: inout [UInt8], region: [Bool]?
    ) -> Scan {
        var result = Scan()
        let count = current.count
        guard count > 0, reference.count == count, low.count == count, high.count == count, flags.count == count,
              ages.count == count, region.map({ $0.count == count }) ?? true else { return result }
        let before = previous.flatMap { $0.count == count ? $0 : nil }
        let mask = region ?? []
        let last = before ?? []
        let shifts = UnsafeMutablePointer<Int>.allocate(capacity: 511)
        let spread = UnsafeMutablePointer<Int>.allocate(capacity: 256)
        shifts.initialize(repeating: 0, count: 511)
        spread.initialize(repeating: 0, count: 256)
        defer {
            shifts.deallocate()
            spread.deallocate()
        }
        var faint: [Int] = []
        var strength: [Int] = []
        var young: [Int] = []
        var youngStrength: [Int] = []
        var total = 0, offset = 0, moved = 0, motion = 0
        current.withUnsafeBufferPointer { currentBuffer in
            reference.withUnsafeBufferPointer { referenceBuffer in
                low.withUnsafeBufferPointer { lowBuffer in
                    high.withUnsafeBufferPointer { highBuffer in
                        mask.withUnsafeBufferPointer { maskBuffer in
                            last.withUnsafeBufferPointer { lastBuffer in
                                flags.withUnsafeMutableBufferPointer { flagBuffer in
                                  ages.withUnsafeMutableBufferPointer { ageBuffer in
                                    guard let now = currentBuffer.baseAddress, let empty = referenceBuffer.baseAddress,
                                          let least = lowBuffer.baseAddress, let most = highBuffer.baseAddress,
                                          let flag = flagBuffer.baseAddress, let age = ageBuffer.baseAddress else { return }
                                    // Prázdné pole má ukazatel taky, proto se ptá na pole, ne na ukazatel.
                                    let watched = region == nil ? nil : maskBuffer.baseAddress
                                    let earlier = before == nil ? nil : lastBuffer.baseAddress
                                    // Posun jasu: medián rozdílu proti prázdnému terči.
                                    var index = 0
                                    while index < count {
                                        if let watched, !watched[index] { index += 1; continue }
                                        shifts[Int(now[index]) &- Int(empty[index]) &+ 255] &+= 1
                                        total &+= 1
                                        index += 1
                                    }
                                    guard total > 0 else { return }
                                    var passed = 0
                                    var value = 0
                                    while value < 511 {
                                        passed &+= shifts[value]
                                        if passed &* 2 >= total { offset = value &- 255; break }
                                        value += 1
                                    }
                                    index = 0
                                    while index < count {
                                        if let watched, !watched[index] { index += 1; continue }
                                        let raw = Int(now[index])
                                        let seen = raw &- offset
                                        let own = Int(empty[index])
                                        var apart = seen &- own
                                        if apart < 0 { apart = 0 &- apart }
                                        spread[apart > 255 ? 255 : apart] &+= 1
                                        let under = Int(least[index]), over = Int(most[index])
                                        // Volně: celý soused. Tak se pozná ruka nebo posunutý terč, ne chvění.
                                        let far: UInt8 = (seen &+ coarse <= under || seen &- coarse >= over) ? 1 : 0
                                        if far == 1 { moved &+= 1 }
                                        if let earlier {
                                            if far != flag[index] {
                                                motion &+= 1
                                            } else if far == 1 {
                                                var step = raw &- Int(earlier[index])
                                                if step < 0 { step = 0 &- step }
                                                if step >= coarse { motion &+= 1 }
                                            }
                                        }
                                        flag[index] = far
                                        // Přísně: buňka smíchaná se sousedem nejvýš napůl (posun o půl buňky).
                                        let bottom = (own &+ under) >> 1, top = (own &+ over) >> 1
                                        let change = seen < bottom ? bottom &- seen : (seen > top ? seen &- top : 0)
                                        if change >= faintest {
                                            let lived = age[index]
                                            if lived < 255 { age[index] = lived &+ 1 }
                                            if lived >= 1 {
                                                faint.append(index)
                                                strength.append(change)
                                            } else {
                                                young.append(index)
                                                youngStrength.append(change)
                                            }
                                        } else {
                                            age[index] = 0
                                        }
                                        index += 1
                                    }
                                  }
                                }
                            }
                        }
                    }
                }
            }
        }
        var noise = 0
        var passed = 0
        for value in 0..<256 where total > 0 {
            passed += spread[value]
            if passed * 2 >= total { noise = value; break }
        }
        result.offset = offset
        result.total = total
        result.moved = moved
        result.motion = motion
        result.limit = threshold(noise: noise)
        if result.limit <= faintest {
            result.cells = faint
            result.fresh = young
        } else {
            for (position, index) in faint.enumerated() where strength[position] >= result.limit { result.cells.append(index) }
            for (position, index) in young.enumerated() where youngStrength[position] >= result.limit { result.fresh.append(index) }
        }
        return result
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
        var cells: [Int] = []
        for index in current.indices where region?[index] ?? true {
            if difference(current, reference, at: index, offset: offset, width: tolerant ? width : nil) >= limit { cells.append(index) }
        }
        return tips(
            changed: cells, limit: limit, width: width, height: height, center: center, minCells: minCells, maxCells: maxCells,
            region: region, vanish: vanish, tolerant: tolerant, toward: toward, hiddenTip: hiddenTip,
            change: { difference(current, reference, at: $0, offset: offset, width: width) }
        )
    }

    /// Hroty nových šipek z buněk, které se proti prázdnému terči změnily (`changed`, vzestupně, práh `limit`).
    /// `change` vrátí změnu jedné buňky: podle ní se za koncem skvrny hledá slabě viditelný hrot.
    static func tips(
        changed marked: [Int],
        limit: Int,
        width: Int,
        height: Int,
        center: NormPoint,
        minCells: Int = 5,
        maxCells: Int = 180,
        region: [Bool]? = nil,
        vanish: NormPoint? = nil,
        tolerant: Bool = false,
        toward: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil,
        hiddenTip: ((SIMD2<Double>) -> SIMD2<Double>?)? = nil,
        change: (Int) -> Int
    ) -> [Tip] {
        let total = width * height
        guard width > 1, height > 1, !marked.isEmpty else { return [] }
        guard region.map({ $0.count == total }) ?? true else { return [] }
        var changed = Array(repeating: false, count: total)
        for index in marked where index >= 0 && index < total { changed[index] = true }
        var seen = Array(repeating: false, count: total)
        var found: [Tip] = []
        let bull = SIMD2(center.x * Double(width), center.y * Double(height))
        let target = vanish.map { SIMD2($0.x * Double(width), $0.y * Double(height)) }
        // Malé kousky změny: hrot, který se od dříku oddělil tam, kde dřík přes hranu pole ztratí kontrast.
        var pieces: [[SIMD2<Double>]] = []
        for start in marked where start >= 0 && start < total && !seen[start] {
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
            var trail: [Int] = []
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
                        if change(index) >= weak {
                            seenChange = true
                            trail.append(index)
                            break
                        }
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
                axis: direction, sure: decided?.sure ?? false, trail: trail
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

/// Hlídá terč a hlásí nové šipky. Drží si „prázdný terč“: jak terč vypadal naposledy, i se šipkami, které
/// už zapsal. Nová šipka je rozdíl proti němu, který chvíli drží na místě.
///
/// Počítá v čase, ne ve snímcích: kamera dává různě snímků za vteřinu a šipka má být zapsaná stejně rychle.
/// (Bez času snímku se bere `frameTime` na snímek.)
///
/// Buňka se bere jako změněná, až když se liší druhý snímek po sobě. Hrana pole, která při chvění kamery
/// jen problikne, tak šipce do rozpoznávání nevstupuje.
///
/// Co kdy platí za prázdný terč:
/// - Na začátku první klidný obraz.
/// - Po zapsané šipce snímek, ve kterém ji poznal. Další šipka, která dopadne, zatímco se ta první
///   ještě počítá, v něm není a zapíše se taky. Nikdy se nečeká na „klidný terč“, do kterého by spadla.
/// - Kolo skončilo nebo hráč hod vrátil: prázdný terč zůstává. Šipky jsou v něm dál, jen se už nepočítají.
/// - Změna na místě známé šipky (dohoupala se, někdo ji vytáhl) se do něj po chvilce klidu doplní
///   a šipka to není. Vytažená šipka tím zmizí i z paměti a do stejného místa jde hodit znovu.
/// - Velká změna (ruka, člověk před terčem) se nepočítá. Když odejde, platí prázdný terč dál: šipka, která
///   mezitím dopadla, je proti němu pořád vidět a zapíše se. Jen když velká změna zůstane (posunutý terč,
///   jiné světlo), vezme se nový.
///
/// Po velké změně, mimo hráčův tah a dokud v terči vězí šipky z minulého kola, je opatrnější (`patient`):
/// šipka musí držet déle, protože u terče bývá ruka.
/// Všechny body jsou v mřížce jasu (0…1).
struct DartWatch {
    /// Ještě nemá prázdný terč: čeká na klidný obraz.
    private(set) var phaseIsSettling = true
    private(set) var disturbed = false
    private(set) var known: [NormPoint] = []
    /// Odhad hrotu z tvaru skvrny u každé zapsané šipky, po jednom na šipku v `known`. Skutečný hrot (`known`)
    /// může ležet jinde: z boku je šipka v obraze dlouhá.
    private var shapes: [NormPoint] = []
    /// Prázdný terč. Dokud se usazuje (`phaseIsSettling`), je to jen snímek, se kterým se porovnává klid.
    private var reference: [UInt8] = []
    /// Meze buněk prázdného terče (`DartBlobs.bounds`).
    private var low: [UInt8] = []
    private var high: [UInt8] = []
    private var tolerantBounds = false
    /// Pořadové číslo prázdného terče. Změní se pokaždé, když se terč změní tak, že síť potřebuje nový obraz
    /// „před šipkou“: nový prázdný terč, zapsaná šipka, vytažená šipka.
    private(set) var referenceSerial = 0
    /// Mapa terče, se kterou byl prázdný terč vzatý.
    private var referenceMap: [Double]?
    private var previous: [UInt8]?
    /// Které buňky se v minulém snímku lišily od prázdného terče (`DartBlobs.scan`).
    private var flags: [UInt8] = []
    /// Kolik snímků po sobě se buňka liší od prázdného terče (`DartBlobs.scan`).
    private var ages: [UInt8] = []

    private var now = 0.0
    private var lastTime: Double?
    /// Odkdy se obraz nehýbe (hrubě: ruka, člověk) a kolik snímků to drží.
    private var calmSince = 0.0
    private var calmFrames = 0
    /// Odkdy se obraz nehýbe ani v malém (letka po dopadu).
    private var stillSince = 0.0
    private var stillFrames = 0
    private var disturbedAt = -Double.infinity
    private var refreshedAt = 0.0

    /// Kandidát na novou šipku.
    private struct Candidate {
        /// Těžiště skvrny: podle něj se pozná v dalším snímku.
        var point: NormPoint
        var streak: Int
        /// Kdy byl vidět poprvé.
        var since: Double
        /// Hroty ze snímků.
        var tips: [NormPoint]
        var members: [Int]
        var trail: [Int]
        var patient: Bool
    }

    /// Stopa šipky v mřížce.
    private struct Trace {
        /// Buňky, které šipka změnila.
        var core: [Int] = []
        /// Totéž s okolím: sem padne i letka, která se pohne.
        var area: Set<Int> = []
        /// Šipka z minulého kola nebo vrácená: čeká se, že ji někdo vytáhne.
        var stale = false
        /// Odkdy se na vytažení čeká.
        var since = 0.0

        var isEmpty: Bool { area.isEmpty }
    }

    private var pending: [Candidate] = []
    /// Stopy zapsaných šipek, po jedné na šipku v `known`.
    private var footprints: [Trace] = []
    /// Stopy toho, co v terči je a do kola se nepočítá: šipky z minulého kola, vrácené a odmítnuté hody.
    private var leftovers: [Trace] = []

    /// Co se má stát se vším, co se od prázdného terče liší, až bude obraz v klidu.
    private enum Absorb {
        /// Nový prázdný terč, staré stopy neplatí (pohnula se kamera).
        case fresh
        /// Je to v terči, do kola to nepatří.
        case leftover
        /// Je to šipka, kterou hráč právě přidal sám.
        case dart
    }

    private var absorbing: Absorb?

    /// Snímek, ve kterém se šipka poznala. Po zápisu z něj bude prázdný terč.
    private struct Latch {
        var luma: [UInt8]
        /// Ostatní skvrny ve snímku: co se v terči změnilo kromě té šipky.
        var others: [[Int]]
        var trail: [Int]
        var map: [Double]?
    }

    private var latchedFrame: Latch?
    /// Buňky skvrny šipky, která čeká na zápis.
    private(set) var latchedMembers: [Int] = []
    /// Směr od letky k hrotu u poslední zapsané šipky, když ho jistě určil tvar (buňky mřížky). Podle něj se učí, jak šipky visí.
    private(set) var latchedAxis: SIMD2<Double>?
    /// Hrot šipky, která čeká na zápis (odhad z tvaru skvrny).
    private(set) var latched: NormPoint?
    /// Šipka čekající na zápis se poznala v opatrném režimu: u terče mohla být ruka.
    private(set) var latchedPatient = false
    private var gridWidth = 0
    private var gridHeight = 0

    /// Odstup snímků, když kamera čas snímku nedá (15 snímků za vteřinu).
    static let frameTime = 1.0 / 15
    /// Jak dlouho musí nová šipka držet na místě.
    static let steadyTime = 0.2
    /// Totéž v opatrném režimu.
    static let patientTime = 0.5
    /// Klid, po kterém se bere první prázdný terč, končí „před terčem někdo je“ a vstřebá se ruční hod.
    static let calmTime = 0.2
    /// Klid, po kterém se změna na místě známé šipky doplní do prázdného terče.
    static let healTime = 0.3
    /// Jak dlouho musí velká změna stát, než se vezme jako nový prázdný terč.
    static let settleTime = 1.5
    /// Jak často se prázdný terč osvěží, když se nic neděje (světlo se během hry pomalu mění).
    static let refreshTime = 1.0
    /// Jak dlouho po velké změně je hlídání opatrné.
    static let waryTime = 1.0
    /// Jak dlouho je hlídání opatrné kvůli šipce, která v terči zůstala z minulého kola. Kdo ji do té doby
    /// nevytáhl, hází přes ni dál, a ruku u terče pak ohlásí velká změna obrazu.
    static let staleTime = 20.0
    /// Kolikátý snímek při `frameTime` šipku zapíše, obyčejně a v opatrném režimu.
    static let steadyFrames = 4
    static let patientFrames = 9
    /// Kolik snímků při `frameTime` musí velká změna stát.
    static let settleFrames = 23
    /// Posun mapy (v obrazu kamery 0…1), po kterém se bere nový prázdný terč. Menší posun šipkami v mřížce
    /// terče nehne: mřížka drží na desce a šipky nad ní se posunou o zlomek buňky.
    static let mapShift = 0.02

    /// Nic se neděje: žádná šipka nečeká na potvrzení a terč je volný.
    var isIdle: Bool { !phaseIsSettling && !disturbed && pending.isEmpty && latched == nil && absorbing == nil }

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

    /// Zahodí prázdný terč a vezme si nový z klidného obrazu (změnilo se přiblížení: mřížka ukazuje jiné pixely).
    mutating func retake() {
        reference = []
        referenceSerial += 1
        phaseIsSettling = true
        disturbed = false
        absorbing = nil
        previous = nil
        footprints = known.map { _ in Trace() }
        leftovers = []
        dropLatch()
    }

    /// Hráč vrátil poslední hody. Šipky v terči nejspíš zůstávají: prázdný terč platí dál, jen se nepočítají.
    mutating func undo(steps: Int) {
        let drop = min(max(0, steps), known.count)
        if drop > 0 {
            known.removeLast(drop)
            shapes.removeLast(min(drop, shapes.count))
            let removed = footprints.suffix(min(drop, footprints.count)).filter { !$0.isEmpty }.map { trace -> Trace in
                var trace = trace
                trace.stale = true
                trace.since = now
                return trace
            }
            leftovers = Array((leftovers + removed).suffix(9))
            footprints.removeLast(min(drop, footprints.count))
        }
        // Šipka, která právě čekala na zápis, se k vráceným hodům nepřidá: vstřebá se do terče.
        if latched != nil { absorbing = .leftover }
        dropLatch()
    }

    /// Kolo skončilo. Jeho šipky se do dalšího nepočítají, v terči ale zatím vězí: prázdný terč s nimi platí dál.
    /// Šipka hozená hned potom (hráč nečeká, až přijde na řadu) je proti němu vidět a zapíše se.
    mutating func endVisit() {
        // Co se zrovna rozpoznávalo, patří ještě k dohranému kolu.
        if latched != nil || !pending.isEmpty { absorbing = .leftover }
        undo(steps: known.count)
    }

    /// Zapíše čekající šipku. `tip` je přesnější poloha hrotu, když ji našla síť; jinak platí odhad z tvaru.
    mutating func confirm(at tip: NormPoint? = nil) {
        guard let latched else {
            pending.removeAll()
            return
        }
        known.append(tip ?? latched)
        shapes.append(latched)
        settleLatch(counted: true, dart: true)
    }

    /// Čekající šipka se nezapíše (v kole už není místo, nebo to šipka nebyla). V terči ale je: vstřebá se
    /// do prázdného terče, ať se nehlásí znovu. `dart` říká, že to šipka je a někdo ji později vytáhne;
    /// u stínu nebo ruky se na nic takového nečeká.
    mutating func reject(dart: Bool = true) {
        guard latched != nil else {
            pending.removeAll()
            return
        }
        settleLatch(counted: false, dart: dart)
    }

    /// Zapíše šipku, kterou kamera nezaznamenala a hráč ji přidal sám. `tip` je její hrot.
    mutating func add(at tip: NormPoint) {
        known.append(tip)
        shapes.append(tip)
        footprints.append(Trace())
        dropLatch()
        absorbing = .dart
    }

    /// Co je v terči teď, už je zapsané nebo se nepočítá (hráč hod zadal sám, házelo se mimo hru): jakmile je
    /// obraz v klidu, vstřebá se to do prázdného terče, ať se totéž nezapíše podruhé.
    mutating func rebase() {
        dropLatch()
        absorbing = .leftover
    }

    /// - Parameters:
    ///   - watching: šipky se hledají. Jinak se jen drží prázdný terč.
    ///   - patient: u terče může být ruka (hráč není na řadě): šipka musí držet déle.
    ///   - time: čas snímku ve vteřinách. Nil = snímky jdou po `frameTime`.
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
        patient: Bool = false,
        time: Double? = nil,
        accept: (NormPoint) -> Bool
    ) -> NormPoint? {
        guard width > 1, height > 1, luma.count == width * height else { return nil }
        let region = region.flatMap { $0.count == luma.count ? $0 : nil }
        if width != gridWidth || height != gridHeight {
            // Jiná mřížka: staré stopy (i ty z minulého kola) v ní neplatí.
            let kept = known, keptShapes = shapes, serial = referenceSerial
            self = DartWatch()
            known = kept
            shapes = keptShapes
            footprints = kept.map { _ in Trace() }
            referenceSerial = serial + 1
            gridWidth = width
            gridHeight = height
        }
        var step = Self.frameTime
        if let time {
            if let lastTime { step = min(max(time - lastTime, 0.001), 0.5) }
            lastTime = time
        }
        now += step
        // Šipka čeká na zápis (síť hledá její hrot). Prázdným terčem pak bude snímek, ve kterém se poznala,
        // takže co mezitím přibude, se pozná hned po zápisu.
        guard latched == nil else { return nil }

        if reference.count != luma.count {
            take(luma, map: map, tolerant: tolerant)
            phaseIsSettling = true
            calmSince = now
            calmFrames = 0
            return nil
        }
        if tolerantBounds != tolerant { rebound(tolerant: tolerant) }
        let scan = DartBlobs.scan(
            current: luma, reference: reference, low: low, high: high, previous: previous, flags: &flags, ages: &ages,
            region: region
        )
        let measured = previous != nil
        previous = luma
        let coarse = max(12, scan.total / 120)

        if phaseIsSettling {
            if scan.moved >= coarse {
                // Obraz se ještě mění: klid se počítá znovu od tohoto snímku.
                take(luma, map: map, tolerant: tolerant)
                calmSince = now
                calmFrames = 0
            } else {
                calmFrames += 1
                if calm(Self.calmTime) {
                    take(luma, map: map, tolerant: tolerant)
                    referenceSerial += 1
                    phaseIsSettling = false
                    stillSince = now
                    stillFrames = 0
                    refreshedAt = now
                }
            }
            return nil
        }

        if measured {
            if scan.motion < coarse {
                calmFrames += 1
            } else {
                calmFrames = 0
                calmSince = now
            }
            if scan.motion <= max(6, scan.moved / 6) {
                stillFrames += 1
            } else {
                stillFrames = 0
                stillSince = now
            }
        }

        let big = max(60, scan.total / 12)
        if scan.moved > big {
            disturbed = true
            disturbedAt = now
            pending.removeAll()
            // Obraz je jiný než prázdný terč, ale už dlouho stojí: posunutý terč, kamera nebo jiné světlo, ne ruka.
            // Bez toho by hlídání čekalo na „volný terč“ navždy.
            if calm(Self.settleTime) {
                take(luma, map: map, tolerant: tolerant)
                referenceSerial += 1
                footprints = known.map { _ in Trace() }
                leftovers = []
                absorbing = nil
                disturbed = false
                disturbedAt = -.infinity
                refreshedAt = now
            }
            return nil
        }
        if disturbed {
            disturbedAt = now
            guard calm(Self.calmTime) else { return nil }
            // Terč je zase volný a prázdný terč platí dál. Co se na něm změnilo, se rozebere níž: vytažené
            // šipky zmizí ze stop, šipka hozená mezitím se zapíše.
            disturbed = false
        }

        let minCells = max(4, scan.total / 2500)
        let offset = scan.offset
        /// Skvrny ze změněných buněk, od největší. Osamělé buňky (šum, hrana pole při chvění) skvrna nejsou.
        func blobs(_ cells: [Int], upTo maxCells: Int) -> [DartBlobs.Tip] {
            guard !cells.isEmpty else { return [] }
            let empty = reference, least = low, most = high
            return DartBlobs.tips(
                changed: cells, limit: scan.limit, width: width, height: height, center: center,
                minCells: minCells, maxCells: maxCells, region: region, vanish: vanish,
                tolerant: tolerant, toward: toward, hiddenTip: hiddenTip,
                change: { index in
                    let seen = Int(luma[index]) - offset, own = Int(empty[index])
                    let bottom = (own + Int(least[index])) >> 1, top = (own + Int(most[index])) >> 1
                    return seen < bottom ? bottom - seen : seen > top ? seen - top : 0
                }
            )
        }
        let largest = max(180, scan.total / 15)

        // Kamera se pohnula o kus: šipky trčí nad deskou a v mřížce terče teď leží jinde. Starý prázdný terč
        // by je ukázal jako nové, takže se vezme nový. Ne ve chvíli, kdy se zrovna rozpoznává šipka
        // (ta už drží aspoň dva snímky; osamělý záblesk rozpoznávání není).
        if let map, let referenceMap, absorbing == nil, !pending.contains(where: { $0.streak >= 2 }), map != referenceMap,
           BoardRefiner.drift(from: referenceMap, to: map) > Self.mapShift {
            absorbing = .fresh
        }
        if let mode = absorbing {
            pending.removeAll()
            // Bez minulého snímku se neví, co se liší trvale: stopa by zůstala prázdná.
            guard measured, calm(Self.calmTime) else { return nil }
            let absorbed = mode == .fresh ? [] : blobs(scan.cells, upTo: largest * 2).flatMap { $0.members + $0.trail }
            absorb(mode, luma: luma, changed: absorbed, map: map, tolerant: tolerant)
            absorbing = nil
            return nil
        }

        var changed = scan.cells
        // Změna na místě šipky, kterou už kamera zná, a chvíli klid: šipka se dohoupala, pohnula, nebo ji někdo
        // vytáhl. Doplní se do prázdného terče.
        if !changed.isEmpty, pending.isEmpty, still(Self.healTime) {
            let traces = footprints + leftovers
            let explained = changed.filter { cell in traces.contains { $0.area.contains(cell) } }
            if !explained.isEmpty {
                heal(explained, luma: luma, offset: scan.offset)
                let healed = Set(explained)
                changed.removeAll { healed.contains($0) }
            }
        }
        let found = blobs(changed, upTo: largest)
        // Nic se neděje (žádná skvrna, jen pár osamělých buněk): prázdný terč se osvěží, ať ho pomalá změna
        // světla nerozejde s obrazem. Šipku tím spolknout nejde: skvrna nesmí být ani v tom, co se změnilo
        // teprve v tomhle snímku (šipka, která právě dopadla, mezi trvalými změnami ještě není).
        if found.isEmpty, pending.isEmpty, still(Self.refreshTime), now - refreshedAt >= Self.refreshTime,
           changed.count + scan.fresh.count <= max(minCells, scan.total / 200),
           blobs((changed + scan.fresh).sorted(), upTo: largest).isEmpty {
            take(luma, map: map, tolerant: tolerant)
            refreshedAt = now
            return nil
        }

        // Hráč není na řadě nebo má kolo plné: prázdný terč se drží dál, šipky se nehledají. Šipka hozená dřív
        // v terči zůstane jako rozdíl proti prázdnému terči a zapíše se, jakmile se hlídat začne.
        guard watching, known.count < 3 else {
            pending.removeAll()
            return nil
        }
        let wary = patient || now - disturbedAt < Self.waryTime
            || leftovers.contains { $0.stale && now - $0.since < Self.staleTime }

        // Vždy jen největší nová skvrna: šipky létají po jedné, menší kusy jsou stín nebo šum.
        let chosen = found.firstIndex { blob in
            let tip = NormPoint(x: blob.x, y: blob.y)
            return accept(tip) && !restsOnScoredDart(blob.members) && !isScoredDartThatMoved(tip, members: blob.members)
        }
        let tip = chosen.map { found[$0] }
        let anchor = tip.map { blob in blob.centroid.map { NormPoint(x: $0.x, y: $0.y) } ?? NormPoint(x: blob.x, y: blob.y) }

        var next: [Candidate] = []
        /// Kandidát, který je vidět v tomhle snímku. Zapsat jde jen ten: snímek bude prázdným terčem.
        var seen: Candidate?
        for item in pending {
            if let tip, let anchor, seen == nil, Self.distance(anchor, item.point) < 0.02 {
                var item = item
                item.point = NormPoint(x: (item.point.x + anchor.x) / 2, y: (item.point.y + anchor.y) / 2)
                item.streak += 1
                item.tips = Array((item.tips + [NormPoint(x: tip.x, y: tip.y)]).suffix(15))
                item.members = tip.members
                item.trail = tip.trail
                item.patient = item.patient || wary
                next.append(item)
                seen = item
            } else if item.streak > 1 {
                var item = item
                item.streak -= 1
                next.append(item)
            }
        }
        if let tip, let anchor, seen == nil {
            // Skvrna je z buněk změněných už druhý snímek: šipka v terči vězí o snímek déle.
            next.append(Candidate(
                point: anchor, streak: 1, since: now - step, tips: [NormPoint(x: tip.x, y: tip.y)],
                members: tip.members, trail: tip.trail, patient: wary
            ))
        }
        pending = next
        guard let ready = seen, let chosen, ready.streak >= 3,
              now - ready.since >= (ready.patient ? Self.patientTime : Self.steadyTime) - 1e-6 else { return nil }
        // Hrot ze všech snímků: medián, ať jeden ujetý snímek polohu nerozhodí.
        let xs = ready.tips.map(\.x).sorted(), ys = ready.tips.map(\.y).sorted()
        let point = NormPoint(x: xs[xs.count / 2], y: ys[ys.count / 2])
        latched = point
        latchedMembers = ready.members
        latchedAxis = tip?.sure == true ? tip?.axis : nil
        latchedPatient = ready.patient
        let others = found.enumerated().filter { $0.offset != chosen }.map { $0.element.members + $0.element.trail }
        latchedFrame = Latch(luma: luma, others: others, trail: ready.trail, map: map)
        return point
    }

    // MARK: Prázdný terč

    private func calm(_ time: Double) -> Bool { calmFrames >= 3 && now - calmSince >= time - 1e-6 }

    private func still(_ time: Double) -> Bool { stillFrames >= 3 && now - stillSince >= time - 1e-6 }

    /// Vezme snímek jako prázdný terč. Pořadové číslo nemění: to se mění jen tam, kde síť potřebuje nový obraz.
    private mutating func take(_ luma: [UInt8], map: [Double]?, tolerant: Bool) {
        reference = luma
        referenceMap = map ?? referenceMap
        rebound(tolerant: tolerant)
        flags = [UInt8](repeating: 0, count: luma.count)
        ages = [UInt8](repeating: 0, count: luma.count)
        previous = nil
    }

    private mutating func rebound(tolerant: Bool) {
        tolerantBounds = tolerant
        (low, high) = DartBlobs.bounds(of: reference, width: gridWidth, height: gridHeight, tolerant: tolerant)
    }

    private mutating func dropLatch() {
        pending.removeAll()
        latched = nil
        latchedFrame = nil
    }

    /// Šipka, která čekala na zápis, je vyřízená: prázdným terčem se stane snímek, ve kterém se poznala.
    /// Jsou v něm všechny její kusy (letka a tělo se ve skvrně občas rozpadnou), takže se žádný nezapíše
    /// jako další šipka. Co dopadlo až po něm, v něm není.
    private mutating func settleLatch(counted: Bool, dart: Bool) {
        defer { dropLatch() }
        guard let frame = latchedFrame else {
            if counted { footprints.append(Trace()) }
            return
        }
        let own = Set(latchedMembers + frame.trail)
        let trace = Trace(
            core: Array(own), area: Self.dilate(own, width: gridWidth, height: gridHeight, by: 2),
            stale: !counted && dart, since: now
        )
        // Co se ve snímku změnilo vedle šipek, které kamera zná: starší šipka, kterou tahle pohnula nebo vyrazila,
        // kus téhle šipky. Skvrna jinde k žádné šipce nepatří a stopu nedostane, jen se vstřebá do prázdného terče.
        let areas = (footprints + leftovers).map(\.area) + [trace.area]
        let beside = frame.others.filter { blob in blob.contains { cell in areas.contains { $0.contains(cell) } } }
        note(beside.flatMap { $0 }.filter { !trace.area.contains($0) })
        if counted {
            footprints.append(trace)
        } else {
            leftovers = Array((leftovers + [trace]).suffix(9))
        }
        take(frame.luma, map: frame.map, tolerant: tolerantBounds)
        referenceSerial += 1
        refreshedAt = now
    }

    /// Vše, co se liší od prázdného terče, do něj vstřebá. `changed` jsou buňky skvrn, které v obraze jsou.
    private mutating func absorb(_ mode: Absorb, luma: [UInt8], changed: [Int], map: [Double]?, tolerant: Bool) {
        switch mode {
        case .fresh:
            footprints = known.map { _ in Trace() }
            leftovers = []
        case .leftover:
            note(changed, stale: true)
        case .dart:
            let rest = note(changed, keep: false)
            if let last = footprints.indices.last, footprints[last].isEmpty, !rest.isEmpty {
                footprints[last] = Trace(core: rest, area: Self.dilate(Set(rest), width: gridWidth, height: gridHeight, by: 2))
            }
        }
        take(luma, map: map, tolerant: tolerant)
        referenceSerial += 1
        refreshedAt = now
    }

    /// Změna na místech známých šipek se doplní do prázdného terče.
    private mutating func heal(_ cells: [Int], luma: [UInt8], offset: Int) {
        for cell in cells {
            reference[cell] = UInt8(clamping: Int(luma[cell]) - offset)
            flags[cell] = 0
            ages[cell] = 0
        }
        forget(Set(cells))
        rebound(tolerant: tolerantBounds)
        referenceSerial += 1
    }

    /// Stopy šipek, které z terče zmizely: změnila se většina toho, co šipka zakrývala.
    /// (Dohoupaná letka změní jen kraj skvrny.) Do stejného místa pak jde hodit znovu.
    private mutating func forget(_ changed: Set<Int>) {
        func gone(_ trace: Trace) -> Bool {
            guard !trace.core.isEmpty else { return false }
            let hit = trace.core.filter { changed.contains($0) }.count
            return Double(hit) >= Double(trace.core.count) * 0.4
        }
        for index in footprints.indices where gone(footprints[index]) { footprints[index] = Trace() }
        leftovers.removeAll(where: gone)
    }

    /// Zapamatuje si změnu, která se právě vstřebává do prázdného terče. Známé šipky, které zmizely, zapomene.
    /// Zbytek (co neleží na žádné známé šipce) vrátí a s `keep` si ho nechá jako stopu, ať se jeho další
    /// pohyb nehlásí jako šipka.
    @discardableResult
    private mutating func note(_ changed: [Int], keep: Bool = true, stale: Bool = false) -> [Int] {
        guard !changed.isEmpty else { return [] }
        forget(Set(changed))
        let traces = footprints + leftovers
        let rest = changed.filter { cell in !traces.contains { $0.area.contains(cell) } }
        if keep, !rest.isEmpty {
            let trace = Trace(
                core: rest, area: Self.dilate(Set(rest), width: gridWidth, height: gridHeight, by: 2), stale: stale, since: now
            )
            leftovers = Array((leftovers + [trace]).suffix(9))
        }
        return rest
    }

    private static func distance(_ lhs: NormPoint, _ rhs: NormPoint) -> Double {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }

    /// Skvrna leží většinou na místě už známé šipky: pohnutá letka nebo dřík, ne nová šipka.
    /// Nová šipka těsně vedle staré má vlastní hrot a tělo mimo její stopu.
    private func restsOnScoredDart(_ members: [Int]) -> Bool {
        let traces = footprints + leftovers
        guard !members.isEmpty, traces.contains(where: { !$0.isEmpty }) else { return false }
        let inside = members.filter { cell in traces.contains { $0.area.contains(cell) } }.count
        return Double(inside) >= Double(members.count) * 0.85
    }

    /// Skvrna s hrotem tam, kde ho má zapsaná šipka, a přes místa, která ta šipka zakrývala: to je ona,
    /// jen se pohnula (trefila ji další, svěsila se). Nová šipka zabodnutá těsně vedle ji nechá na místě,
    /// takže se počítá.
    private func isScoredDartThatMoved(_ tip: NormPoint, members: [Int]) -> Bool {
        for (index, shape) in shapes.enumerated() where Self.distance(tip, shape) < 0.012 {
            guard index < footprints.count, !footprints[index].core.isEmpty else { return true }
            let core = footprints[index].core
            let blob = Set(members)
            let vacated = core.filter { blob.contains($0) }.count
            if Double(vacated) >= Double(core.count) * 0.25 { return true }
        }
        return false
    }

    private static func dilate(_ cells: Set<Int>, width: Int, height: Int, by radius: Int) -> Set<Int> {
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

    /// Čte jas do mřížky terče z obrazu kamery: přes mapu deska → obraz (0…1), v každé buňce průměr ze čtyř
    /// bodů, každý bilineárně mezi pixely (hrana pole se tak při chvění o zlomek pixelu mění plynule, ne skokem).
    ///
    /// Kam v obraze která buňka sahá, závisí jen na mapě a velikosti obrazu. Spočítá se to jednou a drží,
    /// dokud se nezmění: na snímek pak zbude jen čtení pixelů. Čte se na každém snímku, takže na ceně
    /// tohohle kroku stojí, kolik snímků za vteřinu kamera stihne.
    nonisolated final class Sampler {
        /// Čtyři body na buňku: poloha levého horního pixelu a váhy mezi pixely (v šedesátičtvrtinách),
        /// složené do jednoho čísla. −1 = bod leží mimo obraz.
        private var taps: [Int] = []
        /// Pro co je `taps` spočítané: velikost obrazu, délka řádku a mapa.
        private var key: [Double] = []

        private func prepare(width: Int, height: Int, rowBytes: Int, camera: [Double]) {
            let wanted = [Double(width), Double(height), Double(rowBytes)] + camera
            guard wanted != key || taps.count != size * size * 4 else { return }
            key = wanted
            let m = PlaneFit.multiply([Double(width), 0, 0, 0, Double(height), 0, 0, 0, 1], camera)
            let cell = 2 * reach / Double(size)
            let offsets = [-0.25, 0.25]
            var built = [Int](repeating: -1, count: size * size * 4)
            var slot = 0
            for row in 0..<size {
                let by = -reach + (Double(row) + 0.5) * cell
                for column in 0..<size {
                    let bx = -reach + (Double(column) + 0.5) * cell
                    for ty in offsets {
                        for tx in offsets {
                            defer { slot += 1 }
                            let x = bx + tx * cell, y = by + ty * cell
                            let w = m[6] * x + m[7] * y + m[8]
                            guard abs(w) > 1e-9 else { continue }
                            let fx = (m[0] * x + m[1] * y + m[2]) / w - 0.5
                            let fy = (m[3] * x + m[4] * y + m[5]) / w - 0.5
                            guard fx >= 0, fy >= 0, fx < Double(width - 1), fy < Double(height - 1) else { continue }
                            let x0 = Int(fx), y0 = Int(fy)
                            let ax = min(63, Int((fx - Double(x0)) * 64)), ay = min(63, Int((fy - Double(y0)) * 64))
                            built[slot] = (y0 * rowBytes + x0) << 12 | ax << 6 | ay
                        }
                    }
                }
            }
            taps = built
        }

        /// Jas v mřížce terče (`size` × `size`). `pixels` je jasová rovina obrazu `width` × `height`
        /// s řádky po `rowBytes` bajtech.
        func sample(_ pixels: UnsafePointer<UInt8>, width: Int, height: Int, rowBytes: Int, camera: [Double]) -> [UInt8] {
            let cells = size * size
            guard width > 1, height > 1, rowBytes >= width, camera.count == 9 else { return [UInt8](repeating: 0, count: cells) }
            prepare(width: width, height: height, rowBytes: rowBytes, camera: camera)
            return [UInt8](unsafeUninitializedCapacity: cells) { output, count in
                count = cells
                taps.withUnsafeBufferPointer { table in
                    guard let tap = table.baseAddress, let out = output.baseAddress else { return }
                    var cell = 0
                    var slot = 0
                    while cell < cells {
                        var sum = 0
                        var used = 0
                        let end = slot &+ 4
                        while slot < end {
                            let entry = tap[slot]
                            slot &+= 1
                            if entry < 0 { continue }
                            let at = entry >> 12, ax = (entry >> 6) & 63, ay = entry & 63
                            let top = Int(pixels[at]) &* (64 &- ax) &+ Int(pixels[at &+ 1]) &* ax
                            let bottom = Int(pixels[at &+ rowBytes]) &* (64 &- ax) &+ Int(pixels[at &+ rowBytes &+ 1]) &* ax
                            sum &+= top &* (64 &- ay) &+ bottom &* ay
                            used &+= 1
                        }
                        // Každý bod má váhu 64 × 64, čtyři body dohromady 2¹⁴.
                        out[cell] = used == 4 ? UInt8(truncatingIfNeeded: sum >> 14) : used > 0 ? UInt8(truncatingIfNeeded: sum / (used &* 4096)) : 0
                        cell &+= 1
                    }
                }
            }
        }
    }

    /// Jas v mřížce terče z jasového obrazu `width` × `height` (řádek po řádku, bez mezer).
    static func sample(_ image: [UInt8], width: Int, height: Int, camera: [Double]) -> [UInt8] {
        guard width > 1, height > 1, image.count >= width * height else { return [UInt8](repeating: 0, count: size * size) }
        return image.withUnsafeBufferPointer { pixels in
            Sampler().sample(pixels.baseAddress!, width: width, height: height, rowBytes: width, camera: camera)
        }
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

import CoreML
import CoreVideo
import Foundation
import simd

/// Neuronová síť, která v obrazu kamery najde čtyři body terče na vnějším drátu doublu: na drátech
/// 5|20, 17|3, 8|11 a 13|6. Z nich je perspektivní mapa i natočení terče (síť ví, který bod je který),
/// takže terč pozná i tam, kde červená a zelená nejsou vidět a čísla nejdou přečíst.
///
/// Je to záchrana, ne náhrada: čtyři body dají mapu s přesností kolem procenta poloměru. Když jsou barevné
/// prstence vidět, mapa se podle nich vždy dorovná na dráty (`BoardRefiner`).
nonisolated final class BoardPointModel: @unchecked Sendable {
    static let shared = BoardPointModel(named: "BoardPoints")

    /// Strana vstupu sítě v pixelech.
    static let size = 384
    static let stride = 4
    static let threshold: Float = 0.3
    /// Jaký díl šířky výřezu má zabrat poloměr doublu. Uprostřed rozsahu, na kterém se síť učila (0,22–0,47).
    static let fill = 0.36
    /// Bod blíž než takhle (v pixelech výřezu) k jeho okraji se nebere. Terč je pak nejspíš zčásti mimo
    /// výřez a síť bod u okraje jen odhaduje; zkusí se jiný výřez.
    static let edge = 8.0

    /// Body desky v pořadí kanálů sítě.
    static let board: [SIMD2<Double>] = [-99.0, 81, 171, -9].map { degrees in
        SIMD2(cos(degrees * .pi / 180), sin(degrees * .pi / 180))
    }

    struct Found: Equatable, Sendable {
        /// Mapa deska → obraz kamery (0…1).
        var matrix: [Double]
        /// Čtyři body v obrazu kamery (0…1), v pořadí `board`.
        var points: [SIMD2<Double>]
        /// Nejnižší jistota ze čtyř bodů.
        var confidence: Double
    }

    private let network: VisionNetwork

    /// Síť je v aplikaci a dá se spustit.
    var isAvailable: Bool { network.isAvailable }

    init(named name: String, bundle: Bundle = .main) {
        network = VisionNetwork(named: name, side: Self.size, bundle: bundle)
    }

    /// Načte síť předem. Volat mimo hlavní vlákno.
    func prepare() {
        network.prepare()
    }

    /// Čtvercový výřez (v pixelech) kolem terče se středem `center` a poloměrem doublu `radius` (zlomek šířky obrazu).
    /// `aspect` je šířka / výška obrazu. Výřez smí přesahovat přes okraj snímku.
    static func crop(center: SIMD2<Double>, radius: Double, aspect: Double) -> CGRect {
        let side = radius / fill
        return CGRect(x: center.x - side / 2, y: center.y - side * aspect / 2, width: side, height: side * aspect)
    }

    /// Největší čtverec uprostřed snímku.
    static func centerCrop(aspect: Double) -> CGRect {
        aspect <= 1
            ? CGRect(x: 0, y: 0.5 - aspect / 2, width: 1, height: aspect)
            : CGRect(x: 0.5 - 0.5 / aspect, y: 0, width: 1 / aspect, height: 1)
    }

    /// Terč ve výřezu `crop` snímku (obraz kamery 0…1). Nil, když síť v aplikaci není, nenašla všechny
    /// čtyři body, nebo body netvoří rozumný terč.
    func find(in frame: CVPixelBuffer, crop: CGRect) -> Found? {
        guard network.isAvailable, crop.width > 0.01, crop.height > 0.01 else { return nil }
        let size = Double(Self.size)
        let toImage: [Double] = [crop.width / size, 0, crop.minX, 0, crop.height / size, crop.minY, 0, 0, 1]
        guard let image = FrameWarp.pixelBuffer(from: frame, toImage: toImage, size: Self.size),
              let found = points(inImage: image) else { return nil }
        let points = found.points.compactMap { PlaneFit.project(toImage, $0) }
        guard points.count == 4, let matrix = Self.map(from: points) else { return nil }
        return Found(matrix: matrix, points: points, confidence: found.confidence)
    }

    /// Čtyři body v už připraveném výřezu (BGRA, `size` × `size`), v jeho pixelech.
    func points(inImage image: CVPixelBuffer) -> (points: [SIMD2<Double>], confidence: Double)? {
        guard let output = network.run(image) else { return nil }
        return Self.decode(heat: output.heat, offset: output.offset, cells: Self.size / Self.stride)
    }

    /// Nejsilnější bod v každém ze čtyř kanálů, v pixelech vstupu. Nil, když některý kanál nic jistého nemá
    /// nebo bod leží těsně u okraje.
    /// `heat` má čtyři kanály po `cells` × `cells` hodnotách, `offset` posuny v ose x a pak y (0…1 buňky).
    static func decode(heat: [Float], offset: [Float], cells: Int, threshold: Float = threshold) -> (points: [SIMD2<Double>], confidence: Double)? {
        let area = cells * cells
        guard cells > 0, heat.count == 4 * area, offset.count == 2 * area else { return nil }
        var points: [SIMD2<Double>] = []
        var weakest = Float.infinity
        for channel in 0..<4 {
            var best = 0
            var value = -Float.infinity
            for index in 0..<area where heat[channel * area + index] > value {
                value = heat[channel * area + index]
                best = index
            }
            guard value >= threshold else { return nil }
            weakest = min(weakest, value)
            let point = SIMD2(
                (Double(best % cells) + Double(offset[best])) * Double(stride),
                (Double(best / cells) + Double(offset[area + best])) * Double(stride)
            )
            let far = Double(cells * stride) - edge
            guard point.x >= edge, point.y >= edge, point.x <= far, point.y <= far else { return nil }
            points.append(point)
        }
        return (points, Double(weakest))
    }

    /// Mapa deska → obraz ze čtyř bodů v pořadí `board`. Nil, když body netvoří terč viděný zepředu.
    static func map(from points: [SIMD2<Double>]) -> [Double]? {
        guard points.count == 4, points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { return nil }
        // Kolem dokola po směru hodin: nahoře, vpravo, dole, vlevo.
        let ring = [points[0], points[3], points[1], points[2]]
        var shortest = Double.infinity, longest = 0.0
        for index in 0..<4 {
            let a = ring[index], b = ring[(index + 1) % 4], c = ring[(index + 2) % 4]
            guard (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x) > 0 else { return nil }
            let span = simd_distance(a, b)
            shortest = min(shortest, span)
            longest = max(longest, span)
        }
        guard shortest > 0.02, longest / shortest < 6,
              let matrix = PlaneFit.homography(board: board, image: points), PlaneFit.invert(matrix) != nil else { return nil }
        // Celý terč i s okolím musí ležet před kamerou.
        let sign = matrix[8]
        for index in 0..<36 {
            let angle = Double(index) / 36 * 2 * .pi
            guard (matrix[6] * cos(angle) * 1.5 + matrix[7] * sin(angle) * 1.5 + matrix[8]) * sign > 0 else { return nil }
        }
        return matrix
    }

    /// Nález terče jen ze sítě, bez dorovnání na barevné prstence.
    static func detection(_ found: Found) -> BoardDetection? {
        guard let center = PlaneFit.project(found.matrix, .zero) else { return nil }
        let rim = (0..<48).compactMap { index -> SIMD2<Double>? in
            let angle = Double(index) / 48 * 2 * .pi
            return PlaneFit.project(found.matrix, SIMD2(cos(angle), sin(angle)) * BoardRefiner.doubleMid)
        }
        guard rim.count == 48 else { return nil }
        // Čtyři body dají mapu zhruba na procento a půl poloměru: použitelná, ale ne „výborná“.
        var detection = BoardDetection(center: center, rim: rim, homography: found.matrix, error: 0.016, boundaries: 20, coverage: 0.85 * found.confidence)
        detection.points = found.points
        detection.pointsFit = Array(repeating: true, count: found.points.count)
        return detection
    }
}

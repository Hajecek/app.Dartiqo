import CoreML
import CoreVideo
import Foundation
import simd

/// Hrot šipky, jak ho v narovnaném obrazu terče našla neuronová síť.
nonisolated struct TipCandidate: Equatable, Sendable {
    /// Místo na desce (vnější double = 1, 20 nahoře, y dolů).
    var board: SIMD2<Double>
    /// Jistota sítě 0…1.
    var confidence: Double
}

/// Neuronová síť na hroty šipek. Běží v telefonu (Core ML), obraz nikam neodchází.
///
/// Vstup je terč narovnaný do pohledu shora (`BoardImage`). Výstup je mřížka čtyřikrát hrubší než vstup:
/// `heat` má v buňce jistotu, že v ní je hrot, a `offset` polohu hrotu uvnitř buňky. Hrot je buňka, která
/// není slabší než žádná sousední; to se hledá až tady, ne v síti (porovnání na rovnost uvnitř sítě vychází
/// na různých čipech různě). Síť vrací všechny hroty v terči, tedy i šipky z dřívějška; která je nová,
/// rozhodne `DartFusion` podle změny obrazu.
nonisolated final class DartTipModel: @unchecked Sendable {
    static let shared = DartTipModel(named: "DartTips")

    /// Strana jedné buňky výstupu v pixelech vstupu.
    static let stride = 4
    /// Od jaké jistoty se bod bere jako hrot. Hodnota, při které síť na ověřovacích snímcích počítala nejlíp.
    static let threshold: Float = 0.35

    private let network: VisionNetwork

    /// Síť je v aplikaci a dá se spustit.
    var isAvailable: Bool { network.isAvailable }

    init(named name: String, bundle: Bundle = .main) {
        network = VisionNetwork(named: name, side: BoardImage.size, bundle: bundle)
    }

    /// Načte síť předem, aby první šipka nečekala. Volat mimo hlavní vlákno.
    func prepare() {
        network.prepare()
    }

    /// Hroty ve snímku kamery. `camera` je mapa deska → obraz kamery (0…1), podle které se terč narovná.
    /// Nil, když model v aplikaci není nebo výpočet selhal.
    func tips(in frame: CVPixelBuffer, camera: [Double]) -> [TipCandidate]? {
        guard network.isAvailable, let image = BoardImage.pixelBuffer(from: frame, camera: camera) else { return nil }
        return tips(inBoardImage: image)
    }

    /// Hroty v už narovnaném obrazu terče (BGRA, `BoardImage.size` × `BoardImage.size`).
    func tips(inBoardImage image: CVPixelBuffer) -> [TipCandidate]? {
        guard let output = network.run(image) else { return nil }
        let cells = BoardImage.size / Self.stride
        guard output.heat.count == cells * cells, output.offset.count == 2 * cells * cells else { return nil }
        return Self.decode(heat: output.heat, offset: output.offset, cells: cells)
    }

    /// Z výstupu sítě body na desce, od nejjistějšího. `heat` má `cells` × `cells` hodnot po řádcích,
    /// `offset` dvakrát tolik: nejdřív posuny v ose x, pak v ose y (0…1 buňky).
    static func decode(heat: [Float], offset: [Float], cells: Int, threshold: Float = threshold, limit: Int = 8) -> [TipCandidate] {
        let area = cells * cells
        guard cells > 0, heat.count == area, offset.count == 2 * area else { return [] }
        // Vrcholy: buňky nad prahem, které nejsou slabší než žádná z osmi sousedních.
        var peaks: [Int] = []
        for index in 0..<area where heat[index] >= threshold {
            let column = index % cells, row = index / cells
            var highest = true
            for y in max(0, row - 1)...min(cells - 1, row + 1) where highest {
                for x in max(0, column - 1)...min(cells - 1, column + 1) where heat[y * cells + x] > heat[index] {
                    highest = false
                    break
                }
            }
            if highest { peaks.append(index) }
        }
        peaks.sort { heat[$0] != heat[$1] ? heat[$0] > heat[$1] : $0 < $1 }
        // Ze stejně silných sousedů (v šestnácti bitech se to stává) zůstane jeden.
        var kept: [Int] = []
        for index in peaks {
            guard kept.count < limit else { break }
            let column = index % cells, row = index / cells
            guard !kept.contains(where: { abs($0 % cells - column) <= 1 && abs($0 / cells - row) <= 1 }) else { continue }
            kept.append(index)
        }
        return kept.map { index in
            let x = (Double(index % cells) + Double(offset[index])) * Double(stride)
            let y = (Double(index / cells) + Double(offset[area + index])) * Double(stride)
            return TipCandidate(board: BoardImage.board(SIMD2(x, y)), confidence: Double(heat[index]))
        }
    }
}

/// Spojí dva pohledy na novou šipku: změnu obrazu proti prázdnému terči (ta ví, která šipka je nová a kde
/// zhruba leží) a hroty ze sítě (ta ví přesně, kde hrot vězí v terči, i když ho tvar skvrny neukáže).
nonisolated enum DartFusion {
    enum Source: Equatable, Sendable {
        /// Hrot odhadnutý z tvaru skvrny. Síť žádný vhodný nenašla, nebo v aplikaci není.
        case shape
        /// Hrot ze sítě.
        case model
    }

    struct Pick: Equatable, Sendable {
        var board: SIMD2<Double>
        var source: Source
        var confidence: Double
    }

    /// Hrot ze sítě do této vzdálenosti od už zapsané šipky patří jí (10 mm).
    static let claim = 0.06
    /// Hrot nové šipky leží nejdál takhle daleko od její skvrny (12 mm). Tenký hrot ve skvrně často chybí.
    static let reach = 0.07

    /// - Parameters:
    ///   - shape: hrot odhadnutý z tvaru skvrny (deska).
    ///   - blob: buňky skvrny nové šipky (deska).
    ///   - known: hroty šipek zapsaných dřív v tomto kole (deska).
    ///   - candidates: hroty ze sítě v aktuálním snímku.
    static func pick(shape: SIMD2<Double>, blob: [SIMD2<Double>], known: [SIMD2<Double>], candidates: [TipCandidate]) -> Pick {
        var fresh = candidates
        // Každá zapsaná šipka si vezme svůj nejbližší hrot. Co zbude, může být nová šipka.
        for dart in known {
            guard let nearest = fresh.indices.min(by: { simd_distance(fresh[$0].board, dart) < simd_distance(fresh[$1].board, dart) }),
                  simd_distance(fresh[nearest].board, dart) <= claim else { continue }
            fresh.remove(at: nearest)
        }
        let body = blob.isEmpty ? [shape] : blob
        let near = fresh.filter { candidate in
            body.contains { simd_distance($0, candidate.board) <= reach }
        }
        guard let best = near.max(by: { $0.confidence < $1.confidence }) else {
            return Pick(board: shape, source: .shape, confidence: 0)
        }
        return Pick(board: best.board, source: .model, confidence: best.confidence)
    }
}

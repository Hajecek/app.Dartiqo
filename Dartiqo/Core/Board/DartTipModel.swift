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

/// Neuronová síť na hrot nové šipky. Běží v telefonu (Core ML), obraz nikam neodchází.
///
/// Dostane dva obrazy terče narovnaného do pohledu shora (`BoardImage`): jak vypadá teď a jak vypadal
/// před šipkou. Vrátí jen hrot šipky, která přibyla, tedy místo, kde vězí v terči. Letka, násadka ani
/// tělo šipky to nejsou, a šipky, které v terči byly už předtím, síť nehlásí.
///
/// Výstup je mřížka čtyřikrát hrubší než vstup: `heat` má v buňce jistotu, že v ní je hrot, a `offset`
/// polohu hrotu uvnitř buňky. Hrot je buňka, která není slabší než žádná sousední; to se hledá až tady,
/// ne v síti (porovnání na rovnost uvnitř sítě vychází na různých čipech různě).
nonisolated final class DartTipModel: @unchecked Sendable {
    static let shared = DartTipModel(named: "DartPair")

    /// Strana jedné buňky výstupu v pixelech vstupu.
    static let stride = 4
    /// Od jaké jistoty je bod jistý hrot: podle takového se učí mapa a to, jak šipky v terči visí.
    static let threshold: Float = 0.35
    /// Slabší bod se bere jen tehdy, když změna obrazu říká, že šipka přibyla, a nic jistějšího síť nemá.
    /// Na testovacích snímcích je i takový bod třikrát ze čtyř ve správném poli, odhad z tvaru skvrny je horší.
    static let floor: Float = 0.1

    private let network: VisionNetwork

    /// Síť je v aplikaci a dá se spustit.
    var isAvailable: Bool { network.isAvailable }

    init(named name: String, bundle: Bundle = .main) {
        network = VisionNetwork(named: name, side: BoardImage.size, inputs: ["image", "reference"], bundle: bundle)
    }

    /// Načte síť předem, aby první šipka nečekala. Volat mimo hlavní vlákno.
    func prepare() {
        network.prepare()
    }

    /// Hroty nových šipek ve snímku kamery. `camera` je mapa deska → obraz kamery (0…1), podle které se terč
    /// narovná, `reference` je narovnaný terč před šipkou (`BoardImage.pixelBuffer`).
    /// Nil, když model v aplikaci není nebo výpočet selhal.
    func tips(in frame: CVPixelBuffer, camera: [Double], reference: CVPixelBuffer) -> [TipCandidate]? {
        guard network.isAvailable, let image = BoardImage.pixelBuffer(from: frame, camera: camera) else { return nil }
        return tips(inBoardImage: image, reference: reference)
    }

    /// Hroty nových šipek ve dvou už narovnaných obrazech terče (BGRA, `BoardImage.size` × `BoardImage.size`):
    /// `image` je terč teď, `reference` před šipkou. Vrací i slabé body (od `floor`), od nejjistějšího.
    func tips(inBoardImage image: CVPixelBuffer, reference: CVPixelBuffer) -> [TipCandidate]? {
        guard let output = network.run([image, reference]) else { return nil }
        let cells = BoardImage.size / Self.stride
        guard output.heat.count == cells * cells, output.offset.count == 2 * cells * cells else { return nil }
        return Self.decode(heat: output.heat, offset: output.offset, cells: cells, threshold: Self.floor)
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

/// Narovnaný obraz terče před šipkou, proti kterému síť hledá, co přibylo. Patří k prázdnému terči,
/// který si drží `DartWatch` (`referenceSerial`): bere se ze stejného snímku kamery.
/// Po zapsané šipce je jím obraz, ve kterém síť tu šipku našla: je hotový, nic se nenarovnává znovu.
///
/// Narovnání trvá pár milisekund a dělá se mimo hlavní vlákno. Kdo se na obraz zeptá dřív, počká na něj
/// (`image(for:wait:)`): bez obrazu „před“ by síť hrot hledat nemohla a zbyl by jen odhad z tvaru skvrny.
nonisolated final class BoardReference: @unchecked Sendable {
    private let ready = NSCondition()
    private var images: [(serial: Int, image: CVPixelBuffer?)] = []
    /// Prázdné terče, ke kterým se obraz už chystá nebo je hotový. Jen z hlavního vlákna.
    private var asked: [Int] = []
    /// Kolik obrazů zůstává (jeden má asi 250 kB).
    static let kept = 6

    /// Obraz k prázdnému terči `serial` se už chystá nebo je hotový.
    func isRequested(_ serial: Int) -> Bool {
        asked.contains(serial)
    }

    /// Zapíše, že se obraz k prázdnému terči `serial` začíná chystat. Volat z hlavního vlákna.
    func request(_ serial: Int) {
        asked = Array((asked.filter { $0 != serial } + [serial]).suffix(Self.kept))
    }

    /// Narovná terč ze snímku kamery a uloží ho k prázdnému terči `serial`.
    func render(_ frame: CVPixelBuffer, camera: [Double], serial: Int) {
        keep(BoardImage.pixelBuffer(from: frame, camera: camera), serial: serial)
    }

    /// Uloží hotový narovnaný obraz k prázdnému terči `serial`. Volat z hlavního vlákna.
    func store(_ image: CVPixelBuffer, serial: Int) {
        request(serial)
        keep(image, serial: serial)
    }

    private func keep(_ image: CVPixelBuffer?, serial: Int) {
        ready.lock()
        defer { ready.unlock() }
        guard !images.contains(where: { $0.serial == serial }) else { return }
        images = Array((images + [(serial, image)]).suffix(Self.kept))
        ready.broadcast()
    }

    /// Obraz terče k prázdnému terči `serial`. Nil, když už se nedrží nebo se nepovedl.
    /// S `wait` na něj počká nejdéle tolik vteřin, pokud se teprve chystá. Čekat jen mimo hlavní vlákno.
    func image(for serial: Int, wait: TimeInterval = 0) -> CVPixelBuffer? {
        let deadline = Date(timeIntervalSinceNow: wait)
        ready.lock()
        defer { ready.unlock() }
        while wait > 0, !images.contains(where: { $0.serial == serial }) {
            guard ready.wait(until: deadline) else { break }
        }
        return images.last { $0.serial == serial }?.image
    }
}

/// Vybere hrot nové šipky. Změna obrazu proti prázdnému terči ví, že šipka přibyla a kde zhruba je vidět
/// (hlavně letka a násadka). Kde vězí hrot, řekne síť. Když žádný nenajde, zbude odhad z tvaru skvrny.
nonisolated enum DartFusion {
    enum Source: Equatable, Sendable {
        /// Hrot odhadnutý z tvaru skvrny. Síť žádný nenašla, nebo v aplikaci není.
        case shape
        /// Hrot ze sítě.
        case model
    }

    struct Pick: Equatable, Sendable {
        var board: SIMD2<Double>
        var source: Source
        var confidence: Double
        /// Síť si je hrotem jistá (jistota aspoň `DartTipModel.threshold`).
        var sure: Bool { source == .model && confidence >= Double(DartTipModel.threshold) }
    }

    /// Hrot leží nejdál takhle daleko od skvrny své šipky (200 mm). Při pohledu z boku je šipka v obraze
    /// dlouhá (z 50° je 16 cm dlouhá šipka na terči promítnutá přes 19 cm) a ve skvrně bývá jen letka:
    /// hrot je pak od ní přes půl terče. Co je ještě dál, k ní nepatří.
    static let reach = 1.2

    /// - Parameters:
    ///   - shape: hrot odhadnutý z tvaru skvrny (deska).
    ///   - blob: buňky skvrny nové šipky (deska).
    ///   - candidates: hroty nových šipek ze sítě.
    static func pick(shape: SIMD2<Double>, blob: [SIMD2<Double>], candidates: [TipCandidate]) -> Pick {
        let body = blob.isEmpty ? [shape] : blob
        let near = candidates.filter { candidate in
            body.contains { simd_distance($0, candidate.board) <= reach }
        }
        guard let best = near.max(by: { $0.confidence < $1.confidence }) else {
            return Pick(board: shape, source: .shape, confidence: 0)
        }
        return Pick(board: best.board, source: .model, confidence: best.confidence)
    }
}

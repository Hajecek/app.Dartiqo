import CoreImage
import CoreVideo
import Foundation
import Vision

nonisolated enum VisionMode: Equatable {
    case calibrate, score
}

nonisolated struct VisionPacket: @unchecked Sendable {
    var bufferWidth: Double
    var bufferHeight: Double
    var previewWidth: Double
    var previewHeight: Double
    var detection: BoardDetection?
    var luma: [UInt8]
    var lumaWidth: Int
    var lumaHeight: Int
    /// Výřez obrazu kamery (0…1), ze kterého je `luma`. Při hlídání šipek jen terč, ať je mřížka jemná.
    var lumaWindow = CGRect(x: 0, y: 0, width: 1, height: 1)
    /// Mapa deska → obraz kamery (0…1), podle které je `luma` narovnaná do mřížky terče (`BoardGrid`).
    /// Mřížka tak drží na terči, i když se kamera hne.
    var lumaBoard: [Double]?
    /// Přiblížení kamery v tomto snímku.
    var zoom = 1.0
    /// Snímek kamery pro síť na hroty. Jen při hlídání šipek, když je mapa terče a síť je v aplikaci.
    var frame: CVPixelBuffer?
    /// Čas snímku ve vteřinách. Hlídání šipek podle něj měří, jak dlouho šipka drží, ať jde snímků kolikkoli.
    var time: Double?
}

/// Terč najde podle barev doublu a triplu. Čísla čte jen občas, aby potvrdila, kde je 20.
/// Když barvy mapu nedají, zkusí ho najít síť (`BoardPointModel`).
nonisolated final class BoardFrameAnalyzer: @unchecked Sendable {
    private let text = VNRecognizeTextRequest()
    private var cachedNumbers: [BoardDetector.Number] = []
    private var frameIndex = 0
    /// Poslední mapa deska → obraz kamery (0…1), ze které se terč sleduje dál.
    private var prior: [Double]?
    /// Mapa, podle které se drží čísla polí (v zápase uložená kalibrace).
    private var anchor: [Double]?
    private var anchorVersion = -1
    /// Snímků po sobě, kdy terč nešel dorovnat.
    private var misses = 0
    /// Uložená mapa je ručně otočená o lichý počet segmentů (barvy na drátech se střídají obráceně).
    /// Zjistí se jednou na začátku zápasu, dokud telefon stojí, a pak se drží.
    private var flipped: Bool?
    /// Ustálená mapa pro mřížku jasu: drobné výkyvy sledování se průměrují, skutečný pohyb se převezme hned.
    private var steady: [Double]?
    /// Přiblížení, ke kterému patří `prior`, `anchor` a `steady`.
    private var mapZoom = 1.0
    /// Hlasy z nápisů čísel na terči. Opraví mapu, kdyby se chytila o segment vedle.
    private var labels = BoardLabels()
    /// Poloha terče, kterou síť v zápase viděla jinde, než ho má mapa. Platí, až když ji uvidí znovu.
    private var moved: [Double]?
    /// Který výřez snímku síť zkusí příště, když v posledním terč nenašla.
    private var rescueTurn = 0
    /// Čte jas do mřížky terče. Drží si, kam která buňka v obraze sahá, dokud se mapa nezmění.
    private let sampler = BoardGrid.Sampler()
    /// Kdy se terč naposledy dorovnával, hledal od nuly a kdy se četla čísla (čas snímku).
    private var trackedAt = -Double.infinity
    private var searchedAt = -Double.infinity
    private var labelledAt = -Double.infinity
    /// Co o terči řeklo poslední dorovnání. Platí i pro snímky mezi dvěma dorovnáními.
    private var held: BoardDetection?
    /// Jak dlouho poslední dorovnání trvalo a jestli při něm terč držel na místě.
    private var trackCost = 0.0
    private var settled = false

    /// Jak dlouho po dorovnání terče se při hlídání šipek jen čte jas. Telefon stojí na stativu a mřížka jasu
    /// drží na terči podle mapy: dorovnávat ji na každém snímku nic nepřidá, jen to bere čas, o který pak
    /// šipka čeká.
    static let trackGap = 0.2
    /// Když terč drží na místě, smí dorovnávání brát nejvýš čtvrtinu času (pauza je trojnásobek toho, jak
    /// dlouho trvalo), nejdéle ale tahle pauza. Na pomalém telefonu by jinak kamera většinu času dorovnávala
    /// a šipku by viděla až po něm.
    static let longestTrackGap = 1.5
    /// Jak často se terč hledá od nuly, když ho dorovnání ztratí, a jak často se čtou čísla kolem něj.
    static let searchGap = 0.4
    static let labelGap = 2.0
    /// Posun mapy (obraz 0…1), pod kterým se mřížka jasu nechává být: je to šum dorovnání, asi pixel.
    static let stillMap = 0.0012

    init() {
        text.recognitionLevel = .fast
        text.usesLanguageCorrection = false
        text.recognitionLanguages = ["en-US"]
        text.customWords = (1...20).map { "\($0)" }
        text.minimumTextHeight = 0.012
    }

    func reset() {
        cachedNumbers = []
        frameIndex = 0
        prior = nil
        steady = nil
        misses = 0
        moved = nil
        rescueTurn = 0
        labels.reset()
        held = nil
        trackedAt = -.infinity
        searchedAt = -.infinity
        labelledAt = -.infinity
        trackCost = 0
        settled = false
    }

    /// Mapa, od které se v zápase začne sledovat a podle které se drží čísla polí.
    func useAnchor(_ matrix: [Double]?, zoom: Double, version: Int) {
        guard version != anchorVersion else { return }
        anchorVersion = version
        anchor = matrix
        prior = matrix
        mapZoom = max(1, zoom)
        steady = nil
        misses = 0
        flipped = nil
        moved = nil
        labels.reset()
        held = nil
        trackedAt = -.infinity
        settled = false
    }

    /// Digitální přiblížení ořízne obraz kolem středu. Mapy se přepočítají na přiblížení snímku,
    /// takže sedí, i když kamera po vstupu do zápasu chvíli běží s jiným přiblížením.
    private func follow(zoom: Double) {
        let zoom = max(1, zoom)
        guard abs(zoom - mapZoom) > 0.005 else { return }
        let k = zoom / mapZoom
        let scale: [Double] = [k, 0, 0.5 * (1 - k), 0, k, 0.5 * (1 - k), 0, 0, 1]
        anchor = anchor.map { PlaneFit.multiply(scale, $0) }
        prior = prior.map { PlaneFit.multiply(scale, $0) }
        steady = nil
        mapZoom = zoom
    }

    /// Dorovnání s pevnou paritou barev. Napoprvé zkusí obě a zapamatuje si tu, která dá mapu skoro stejnou
    /// jako výchozí, zatímco druhá nesedí. Jinak by se sledování mohlo chytit o segment vedle a čísla polí
    /// by byla posunutá (18 jako 1, 20 jako 5).
    private func track(_ chroma: ChromaImage, from matrix: [Double]) -> BoardDetection? {
        if let flipped { return BoardRefiner.track(chroma, prior: matrix, flipped: flipped) }
        let standard = BoardRefiner.track(chroma, prior: matrix, flipped: false)
        let turned = BoardRefiner.track(chroma, prior: matrix, flipped: true)
        func close(_ found: BoardDetection?) -> Bool {
            guard let map = found?.homography else { return false }
            return BoardRefiner.drift(from: matrix, to: map) < 0.01
        }
        if close(standard), !close(turned) {
            flipped = false
            return standard
        }
        if close(turned), !close(standard) {
            flipped = true
            return turned
        }
        return nil
    }

    /// Terč dorovnaný z minulé polohy. Když to nejde, hledá se od nuly a čísla polí se srovnají podle `anchor`.
    private func follow(_ chroma: ChromaImage, search: Bool, global: () -> BoardDetection?) -> BoardDetection? {
        if let prior, let tracked = track(chroma, from: prior) {
            self.prior = tracked.homography
            misses = 0
            return tracked
        }
        misses += 1
        guard search else { return nil }
        // Velký posun: okraj terče podle barev dá nový střed a velikost, natočení a sklon zůstanou z minula.
        if let reference = prior ?? anchor, let guess = BoardRefiner.recentred(reference, in: chroma),
           let tracked = track(chroma, from: guess) {
            prior = tracked.homography
            misses = 0
            return tracked
        }
        guard var found = global(), let matrix = found.homography else {
            if misses > 50 { prior = nil }
            return nil
        }
        if let reference = prior ?? anchor, let aligned = BoardRefiner.aligned(matrix, to: reference) {
            found.homography = aligned.matrix
        }
        // Celou mapu ještě dorovnat na okraje prstenců.
        if let refined = found.homography.flatMap({ track(chroma, from: $0) }) {
            found = refined
        }
        prior = found.homography
        misses = 0
        return found
    }

    /// Buněk přes šířku výřezu s terčem. Terč má pak v mřížce poloměr kolem 75 buněk (asi 2,3 mm na buňku).
    static let windowColumns = 220

    /// - Parameter time: čas snímku ve vteřinách. Podle něj se řídí, jak často se terč dorovnává.
    func makePacket(
        _ buffer: CVPixelBuffer, preview: CGSize, mode: VisionMode, window: CGRect? = nil, zoom: Double = 1,
        time: Double = CFAbsoluteTimeGetCurrent()
    ) -> VisionPacket {
        let width = Double(CVPixelBufferGetWidth(buffer))
        let height = Double(CVPixelBufferGetHeight(buffer))
        var packet = VisionPacket(
            bufferWidth: width, bufferHeight: height,
            previewWidth: Double(preview.width), previewHeight: Double(preview.height),
            detection: nil, luma: [], lumaWidth: 0, lumaHeight: 0
        )
        frameIndex += 1
        packet.zoom = zoom
        packet.time = time
        if mode == .score {
            follow(zoom: zoom)
            // Čas se vrátil (jiná kamera, nový běh): dorovnat hned.
            if time < trackedAt - Self.longestTrackGap { trackedAt = -.infinity; searchedAt = -.infinity; labelledAt = -.infinity }
            // Jas se čte přímo v souřadnicích terče, takže chvění nebo posun kamery prázdný terč nerozhodí
            // a šipka je rovnou na desce. Mapu k tomu stačí dorovnat párkrát za vteřinu.
            let gap = settled ? min(Self.longestTrackGap, max(Self.trackGap, trackCost * 3)) : Self.trackGap
            if time - trackedAt >= gap {
                let started = CFAbsoluteTimeGetCurrent()
                track(buffer, time: time)
                trackCost = CFAbsoluteTimeGetCurrent() - started
                // Pauza se počítá od konce dorovnání: snímky, které přišly během něj, kamera zahodila.
                trackedAt = time + trackCost
            }
            packet.detection = held
            if let map = steady, let grid = LumaGrid.board(buffer, camera: map, sampler: sampler) {
                packet.luma = grid
                packet.lumaWidth = BoardGrid.size
                packet.lumaHeight = BoardGrid.size
                packet.lumaBoard = map
                if DartTipModel.shared.isAvailable { packet.frame = buffer }
            }
            return packet
        }

        guard let chroma = ChromaPlane.read(buffer, maxWidth: 320) else { return packet }
        let scan = BoardDetector.scan(chroma)
        if let scan, frameIndex % 4 == 1 {
            cachedNumbers = readNumbers(buffer, scan: scan)
        }
        let found = scan.map { BoardDetector.solve($0, numbers: cachedNumbers) }
        if var found, let matrix = found.homography {
            // Barvy a čísla daly celou mapu: čísla polí podle ní, jen se zpřesní na okraje prstenců.
            if let refined = BoardRefiner.track(chroma, prior: matrix) {
                found = refined
            }
            prior = found.homography
            misses = 0
            packet.detection = found
        } else if let prior, let tracked = BoardRefiner.track(chroma, prior: prior) {
            // Hranice segmentů tenhle snímek nevyšly (odlesk, ruka, pohyb), terč ale drží z minula.
            self.prior = tracked.homography
            packet.detection = tracked
        } else {
            misses += 1
            if misses > 8 { prior = nil }
            packet.detection = found
            // Barvy mapu nedaly (odlesk, jiné barvy terče, málo světla). Čtyři body na drátech najde síť.
            if let rescued = rescue(buffer, chroma: chroma, scan: scan) {
                prior = rescued.homography
                misses = 0
                packet.detection = rescued
            }
        }
        return packet
    }

    /// Dorovná mapu terče na tento snímek (hlídání šipek) a podle ní ustálí mapu pro mřížku jasu.
    private func track(_ buffer: CVPixelBuffer, time: Double) {
        guard let chroma = ChromaPlane.read(buffer, maxWidth: 320) else { return }
        // Hledání od nuly a čtení čísel jsou drahé, stačí občas.
        let search = time - searchedAt >= Self.searchGap
        if search { searchedAt = time }
        var found: BoardDetection?
        if prior != nil || search {
            found = follow(chroma, search: search) {
                guard let found = BoardDetector.detect(chroma), found.homography != nil else { return nil }
                return found
            }
        }
        // Barvy terč neudržely. Síť ověří, jestli pořád leží tam, kde ho má mapa, a ta se pak drží dál.
        if found == nil, search, let kept = hold(buffer, chroma: chroma) {
            found = kept
        }
        // Občas přečte čísla na kroužku kolem terče a ověří, že 20 je opravdu tam, kde ji má mapa.
        if time - labelledAt >= Self.labelGap, let map = prior {
            labelledAt = time
            let numbers = BoardLabels.offsets(readNumbers(buffer, camera: map), camera: map)
            if let shift = labels.add(numbers) {
                prior = BoardLabels.relabel(map, by: shift)
                anchor = anchor.map { BoardLabels.relabel($0, by: shift) }
                if shift % 2 != 0 { flipped = flipped.map { !$0 } }
                steady = nil
                labels.reset()
                found = nil
            }
        }
        held = found
        settled = false
        guard let map = prior else {
            steady = nil
            return
        }
        // Mapa pro mřížku jasu se hýbe, jen když se terč v obraze opravdu posunul. Šum dorovnání by jinak
        // každý snímek posunul mřížku o zlomek buňky: zbytečně by se přepočítávalo, kam buňky sahají,
        // a hrany polí by proti prázdnému terči poblikávaly.
        if let steady, BoardRefiner.drift(from: steady, to: map) < Self.stillMap {
            settled = found != nil
            return
        }
        steady = BoardRefiner.smoothed(steady, toward: map)
    }

    // MARK: Záchrana sítí

    /// Posun mapy (obraz 0…1), do kterého síť potvrzuje, že terč leží tam, kde ho má mapa. Asi 5 % poloměru terče.
    static let holdTolerance = 0.015

    /// Výřezy snímku, ve kterých síť terč hledá: kolem poslední známé mapy, kolem okraje z barev a střed snímku.
    static func crops(reference: [Double]?, scan: BoardDetector.Scan?, aspect: Double) -> [CGRect] {
        var crops: [CGRect] = []
        if let reference, let center = PlaneFit.project(reference, .zero) {
            let radii = (0..<16).compactMap { index -> Double? in
                let angle = Double(index) / 16 * 2 * .pi
                guard let point = PlaneFit.project(reference, SIMD2(cos(angle), sin(angle))) else { return nil }
                return hypot(point.x - center.x, (point.y - center.y) / aspect)
            }
            if radii.count == 16 {
                crops.append(BoardPointModel.crop(center: center, radius: radii.reduce(0, +) / 16, aspect: aspect))
            }
        }
        if let scan, scan.width > 0, scan.height > 0 {
            crops.append(BoardPointModel.crop(
                center: SIMD2(scan.center.x / Double(scan.width), scan.center.y / Double(scan.height)),
                radius: scan.radius / BoardDetector.doubleMid / Double(scan.width), aspect: aspect
            ))
        }
        crops.append(BoardPointModel.centerCrop(aspect: aspect))
        return crops
    }

    /// Čtyři body terče ze sítě. Na jeden snímek zkusí jeden výřez; když v něm terč není, příště zkusí další.
    private func points(_ buffer: CVPixelBuffer, reference: [Double]?, scan: BoardDetector.Scan?) -> BoardPointModel.Found? {
        let model = BoardPointModel.shared
        guard model.isAvailable else { return nil }
        let aspect = Double(CVPixelBufferGetWidth(buffer)) / Double(max(1, CVPixelBufferGetHeight(buffer)))
        let crops = Self.crops(reference: reference, scan: scan, aspect: aspect)
        guard let found = model.find(in: buffer, crop: crops[rescueTurn % crops.count]) else {
            rescueTurn += 1
            return nil
        }
        rescueTurn = 0
        return found
    }

    /// Kalibrace: mapa ze čtyř bodů sítě. Když jsou vidět aspoň barevné prstence, dorovná se podle nich na dráty.
    private func rescue(_ buffer: CVPixelBuffer, chroma: ChromaImage, scan: BoardDetector.Scan?) -> BoardDetection? {
        guard let found = points(buffer, reference: prior, scan: scan) else { return nil }
        return BoardRefiner.track(chroma, prior: found.matrix) ?? BoardPointModel.detection(found)
    }

    /// Zápas: terč nejde sledovat podle barev. Když ho síť vidí tam, kde ho má mapa, mapa se drží (je přesnější
    /// než čtyři body ze sítě). Když ho dvakrát po sobě vidí jinde, vezme se nová poloha. Bez terče v záběru nic,
    /// takže telefon odložený na stůl nic nezapíše.
    private func hold(_ buffer: CVPixelBuffer, chroma: ChromaImage) -> BoardDetection? {
        guard let reference = prior ?? anchor,
              let seen = points(buffer, reference: reference, scan: nil),
              let aligned = BoardRefiner.aligned(seen.matrix, to: reference) else {
            moved = nil
            return nil
        }
        if aligned.deviation <= Self.holdTolerance {
            prior = reference
            misses = 0
            moved = nil
            return BoardPointModel.detection(BoardPointModel.Found(matrix: reference, points: seen.points, confidence: seen.confidence))
        }
        guard let previous = moved, BoardRefiner.drift(from: previous, to: aligned.matrix) <= Self.holdTolerance else {
            moved = aligned.matrix
            return nil
        }
        moved = nil
        misses = 0
        if let tracked = track(chroma, from: aligned.matrix) {
            prior = tracked.homography
            return tracked
        }
        prior = aligned.matrix
        return BoardPointModel.detection(BoardPointModel.Found(matrix: aligned.matrix, points: seen.points, confidence: seen.confidence))
    }

    private func readNumbers(_ buffer: CVPixelBuffer, scan: BoardDetector.Scan) -> [BoardDetector.Number] {
        let cx = scan.center.x / Double(scan.width)
        let cy = scan.center.y / Double(scan.height)
        let rx = scan.radius / Double(scan.width) * 1.6
        let ry = scan.radius / Double(scan.height) * 1.6
        let roi = CGRect(x: cx - rx, y: (1 - cy) - ry, width: rx * 2, height: ry * 2)
        return readNumbers(buffer, roi: roi)
    }

    /// Čísla kolem terče podle mapy deska → obraz kamery (0…1).
    private func readNumbers(_ buffer: CVPixelBuffer, camera: [Double]) -> [BoardDetector.Number] {
        let ring = (0..<36).compactMap { index -> SIMD2<Double>? in
            let angle = Double(index) / 36 * 2 * .pi
            return PlaneFit.project(camera, SIMD2(cos(angle), sin(angle)) * 1.45)
        }
        guard ring.count == 36 else { return [] }
        let minX = ring.map(\.x).min()!, maxX = ring.map(\.x).max()!
        let minY = ring.map(\.y).min()!, maxY = ring.map(\.y).max()!
        // Vision má počátek vlevo dole.
        return readNumbers(buffer, roi: CGRect(x: minX, y: 1 - maxY, width: maxX - minX, height: maxY - minY))
    }

    /// Střed rámečku z Vision (0…1 vůči výřezu, počátek vlevo dole) v obrazu kamery (0…1, počátek vlevo nahoře).
    static func imagePoint(_ box: CGRect, in roi: CGRect) -> SIMD2<Double> {
        let x = roi.minX + box.midX * roi.width
        let y = roi.minY + box.midY * roi.height
        return SIMD2(Double(x), Double(1 - y))
    }

    private func readNumbers(_ buffer: CVPixelBuffer, roi area: CGRect) -> [BoardDetector.Number] {
        let roi = area.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !roi.isNull, roi.width > 0.05, roi.height > 0.05 else { return [] }
        text.regionOfInterest = roi
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        guard (try? handler.perform([text])) != nil else { return [] }
        var best: [Int: (confidence: Float, number: BoardDetector.Number)] = [:]
        for observation in text.results ?? [] {
            guard let candidate = observation.topCandidates(1).first, candidate.confidence >= 0.3 else { continue }
            let raw = candidate.string
                .uppercased()
                .replacingOccurrences(of: "O", with: "0")
                .replacingOccurrences(of: "I", with: "1")
                .replacingOccurrences(of: "L", with: "1")
                .trimmingCharacters(in: .whitespaces)
            guard let value = Int(raw), raw == "\(value)", (1...20).contains(value) else { continue }
            // Vision vrací polohu vůči výřezu (regionOfInterest), ne vůči celému obrazu. Počátek vlevo dole.
            let box = observation.boundingBox
            let number = BoardDetector.Number(value: value, point: Self.imagePoint(box, in: roi))
            if best[value].map({ $0.confidence < candidate.confidence }) ?? true {
                best[value] = (candidate.confidence, number)
            }
        }
        return best.values.map(\.number)
    }
}

/// Snímek z kamery pro ruční kalibraci. Stejně otočený jako obraz, ze kterého se počítá.
nonisolated enum FrameSnapshot {
    private static let context = CIContext(options: [.cacheIntermediates: false])

    static func image(_ buffer: CVPixelBuffer) -> CGImage? {
        let image = CIImage(cvPixelBuffer: buffer)
        return context.createCGImage(image, from: image.extent)
    }
}

/// Druhá rovina YUV bufferu: střídavě Cb a Cr v poloviční velikosti.
private enum ChromaPlane {
    nonisolated static func read(_ buffer: CVPixelBuffer, maxWidth: Int) -> ChromaImage? {
        let format = CVPixelBufferGetPixelFormatType(buffer)
        guard format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
              CVPixelBufferGetPlaneCount(buffer) >= 2 else { return nil }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let planeWidth = CVPixelBufferGetWidthOfPlane(buffer, 1)
        let planeHeight = CVPixelBufferGetHeightOfPlane(buffer, 1)
        guard planeWidth > 8, planeHeight > 8, let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 1) else { return nil }
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(buffer, 1)
        let pointer = base.assumingMemoryBound(to: UInt8.self)
        let step = max(1, Int((Double(planeWidth) / Double(maxWidth)).rounded(.up)))
        let width = planeWidth / step
        let height = planeHeight / step
        var cb = [UInt8](repeating: 0, count: width * height)
        var cr = [UInt8](repeating: 0, count: width * height)
        for row in 0..<height {
            let line = pointer + row * step * rowBytes
            for column in 0..<width {
                let offset = column * step * 2
                cb[row * width + column] = line[offset]
                cr[row * width + column] = line[offset + 1]
            }
        }
        return ChromaImage(width: width, height: height, cb: cb, cr: cr)
    }
}

private enum LumaGrid {
    /// Jas v mřížce terče (`BoardGrid`): buňka po buňce přes mapu deska → obraz kamery, průměr ze čtyř bodů v buňce.
    static func board(_ buffer: CVPixelBuffer, camera: [Double], sampler: BoardGrid.Sampler) -> [UInt8]? {
        let format = CVPixelBufferGetPixelFormatType(buffer)
        guard format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
              camera.count == 9 else { return nil }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let width = CVPixelBufferGetWidthOfPlane(buffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(buffer, 0)
        guard width > 1, height > 1, let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 0) else { return nil }
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        let pointer = base.assumingMemoryBound(to: UInt8.self)
        return sampler.sample(pointer, width: width, height: height, rowBytes: rowBytes, camera: camera)
    }

    static func sample(_ buffer: CVPixelBuffer, columns: Int, rows: Int, window: CGRect) -> (samples: [UInt8], width: Int, height: Int) {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let format = CVPixelBufferGetPixelFormatType(buffer)
        if format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange {
            return read(plane: 0, of: buffer, columns: columns, rows: rows, window: window, bgra: false)
        }
        return read(plane: 0, of: buffer, columns: columns, rows: rows, window: window, bgra: format == kCVPixelFormatType_32BGRA)
    }

    private static func read(plane: Int, of buffer: CVPixelBuffer, columns: Int, rows: Int, window: CGRect, bgra: Bool) -> (samples: [UInt8], width: Int, height: Int) {
        let fullWidth = CVPixelBufferGetWidthOfPlane(buffer, plane)
        let fullHeight = CVPixelBufferGetHeightOfPlane(buffer, plane)
        guard fullWidth > 1, fullHeight > 1, let base = CVPixelBufferGetBaseAddressOfPlane(buffer, plane) else { return ([], 0, 0) }
        let originX = max(0, min(fullWidth - 2, Int(window.minX * Double(fullWidth))))
        let originY = max(0, min(fullHeight - 2, Int(window.minY * Double(fullHeight))))
        let width = max(2, min(fullWidth - originX, Int((window.width * Double(fullWidth)).rounded())))
        let height = max(2, min(fullHeight - originY, Int((window.height * Double(fullHeight)).rounded())))
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(buffer, plane)
        let pointer = base.assumingMemoryBound(to: UInt8.self)
        var samples = Array(repeating: UInt8(0), count: columns * rows)
        let taps = max(1, min(4, min(width / columns, height / rows)))
        for row in 0..<rows {
            let top = originY + row * height / rows
            let cellHeight = max(1, (row + 1) * height / rows - row * height / rows)
            for column in 0..<columns {
                let left = originX + column * width / columns
                let cellWidth = max(1, (column + 1) * width / columns - column * width / columns)
                var sum = 0
                for ty in 0..<taps {
                    let y = min(fullHeight - 1, top + (ty * 2 + 1) * cellHeight / (taps * 2))
                    for tx in 0..<taps {
                        let x = min(fullWidth - 1, left + (tx * 2 + 1) * cellWidth / (taps * 2))
                        if bgra {
                            let pixel = pointer + y * rowBytes + x * 4
                            sum += (Int(pixel[2]) * 77 + Int(pixel[1]) * 150 + Int(pixel[0]) * 29) >> 8
                        } else {
                            sum += Int(pointer[y * rowBytes + x])
                        }
                    }
                }
                samples[row * columns + column] = UInt8(min(255, sum / (taps * taps)))
            }
        }
        return (samples, columns, rows)
    }
}

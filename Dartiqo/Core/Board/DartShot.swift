import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import UniformTypeIdentifiers
import simd

/// Co kamera drží k jednomu hodu, aby ho šlo opravit přímo na fotce: narovnaný terč se šipkou,
/// terč před ní a mapa, se kterou se hod počítal.
nonisolated struct DartShot: @unchecked Sendable, Identifiable {
    let id = UUID()
    /// Narovnaný terč se šipkou (`BoardImage`, BGRA). Stejný obraz dostala síť.
    var image: CVPixelBuffer
    /// Narovnaný terč před šipkou. Nil, když ho kamera neměla.
    var reference: CVPixelBuffer?
    /// Mapa deska → obraz kamery (0…1), podle které je obraz narovnaný.
    var camera: [Double]
    /// Naučená korekce mapy v okamžiku hodu (`BoardCalibration.learned`).
    var learned: [Double]?
    /// Hrot, jak ho kamera určila. Nil u šipky, kterou kamera nezaznamenala a hráč ji přidává sám.
    var found: DartFusion.Pick?
    /// Přiblížení kamery při hodu.
    var zoom = 1.0

    /// Bod desky na fotce (0…1 přes celou fotku, vlevo nahoře). Pixel fotky je čtverec, bod desky
    /// leží v jeho středu (`BoardImage.pixel`), proto ten půlpixel.
    static func unit(_ board: SIMD2<Double>) -> SIMD2<Double> {
        (BoardImage.pixel(board) + SIMD2(repeating: 0.5)) / Double(BoardImage.size)
    }

    static func board(unit: SIMD2<Double>) -> SIMD2<Double> {
        BoardImage.board(unit * Double(BoardImage.size) - SIMD2(repeating: 0.5))
    }

    /// Obraz terče k zobrazení a uložení. Kopie, na `buffer` už nesahá.
    static func picture(_ buffer: CVPixelBuffer) -> CGImage? {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA else { return nil }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer), let context = CGContext(
            data: base, width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer), bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        return context.makeImage()
    }
}

extension DartShot {
    /// Mapa terče na fotce (deska → fotka 0…1) i s naučenou korekcí: podle ní se kreslí dráty
    /// a určuje pole pod bodem, stejně jako v zápase.
    static func mapper(learned: [Double]?) -> BoardMapper? {
        let scale = 1 / (2 * BoardImage.reach)
        let shift = 0.5 + 0.5 / Double(BoardImage.size)
        guard var calibration = BoardCalibration(homography: [scale, 0, shift, 0, scale, shift, 0, 0, 1], previewAspect: 1) else { return nil }
        calibration.learned = learned
        let mapper = BoardMapper(calibration: calibration)
        return mapper.isReady ? mapper : nil
    }

    /// Pole, do kterého patří bod desky `board`.
    func dart(at board: SIMD2<Double>) -> Dart {
        let point = Self.unit(board)
        return Self.mapper(learned: learned)?.dart(at: NormPoint(x: point.x, y: point.y)) ?? .miss
    }
}

/// Dvojice snímků z oprav: terč před šipkou a po ní a hrot, který označil hráč. Zůstávají v telefonu,
/// dokud je hráč sám nevyexportuje. Jsou to skutečné fotky jeho terče a šipek se správnou odpovědí,
/// na kterých se dá síť na hroty dotrénovat.
///
/// Ke každé opravě tři soubory: `<id>.json` (`Record`), `<id>-after.jpg` a `<id>-before.jpg`.
nonisolated struct TipSamples: Sendable {
    enum Kind: String, Codable, Sendable {
        /// Kamera šipku zapsala jinde, hráč posunul hrot.
        case corrected
        /// Kamera šipku nezaznamenala, hráč ji přidal.
        case added
    }

    struct Point: Codable, Equatable, Sendable {
        var x: Double
        var y: Double
    }

    struct Found: Codable, Equatable, Sendable {
        /// Kde hrot určila kamera (pixely fotky).
        var x: Double
        var y: Double
        /// `model` = síť, `shape` = odhad z tvaru skvrny.
        var source: String
        var confidence: Double
    }

    struct Record: Codable, Equatable, Sendable {
        var version = 1
        var id: String
        var date: Date
        var kind: Kind
        /// Soubor se snímkem terče se šipkou.
        var image: String
        /// Soubor se snímkem terče před šipkou.
        var reference: String?
        /// Strana snímků v pixelech a kolik poloměrů doublu je od bullu k okraji (`BoardImage`).
        var size: Int
        var reach: Double
        /// Hrot označený hráčem v pixelech snímku. Celé číslo je střed pixelu, stejně jako u značek při tréninku.
        var tip: Point
        /// Pole, které z hrotu vyšlo (0 = mimo, 25 = bull).
        var segment: Int
        var multiplier: Int
        var label: String
        var found: Found?
        /// Mapa deska → obraz kamery (0…1) a přiblížení při hodu.
        var camera: [Double]
        var zoom: Double
    }

    /// Opravy v telefonu.
    static let shared = TipSamples(
        directory: URL.applicationSupportDirectory.appendingPathComponent("dart-corrections", isDirectory: true)
    )

    let directory: URL
    /// Nejvýš tolik oprav. Starší uvolní místo novým (jedna má kolem 300 kB).
    var limit = 300

    /// Uloží opravu. `tip` je hrot na desce. Volat mimo hlavní vlákno: kóduje dva snímky.
    @discardableResult
    func save(
        _ shot: DartShot, tip: SIMD2<Double>, segment: Int, multiplier: Int, label: String, kind: Kind, date: Date = Date()
    ) -> Record? {
        let files = FileManager.default
        guard (try? files.createDirectory(at: directory, withIntermediateDirectories: true)) != nil,
              let picture = DartShot.picture(shot.image) else { return nil }
        // Na celé vteřiny: tak se datum zapíše do souboru.
        let date = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
        let id = Self.stamp.string(from: date) + "-" + UUID().uuidString.prefix(8).lowercased()
        let pixel = BoardImage.pixel(tip)
        var record = Record(
            id: id, date: date, kind: kind, image: "\(id)-after.jpg", reference: nil,
            size: BoardImage.size, reach: BoardImage.reach, tip: Point(x: pixel.x, y: pixel.y),
            segment: segment, multiplier: multiplier, label: label, found: nil, camera: shot.camera, zoom: shot.zoom
        )
        if let found = shot.found {
            let was = BoardImage.pixel(found.board)
            record.found = Found(x: was.x, y: was.y, source: found.source == .model ? "model" : "shape", confidence: found.confidence)
        }
        guard Self.write(picture, to: directory.appendingPathComponent(record.image)) else { return nil }
        if let before = shot.reference.flatMap(DartShot.picture) {
            let name = "\(id)-before.jpg"
            if Self.write(before, to: directory.appendingPathComponent(name)) { record.reference = name }
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(record),
              (try? data.write(to: directory.appendingPathComponent("\(id).json"), options: .atomic)) != nil else {
            remove(id)
            return nil
        }
        prune()
        return record
    }

    /// Uložené opravy od nejstarší.
    func records() -> [Record] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return ids().compactMap { id in
            guard let data = try? Data(contentsOf: directory.appendingPathComponent("\(id).json")) else { return nil }
            return try? decoder.decode(Record.self, from: data)
        }
    }

    var count: Int { ids().count }

    /// Všechny opravy v jednom souboru zip v dočasné složce. Nil, když žádné nejsou.
    func archive() -> URL? {
        guard count > 0 else { return nil }
        var result: URL?
        var failure: NSError?
        NSFileCoordinator().coordinate(readingItemAt: directory, options: .forUploading, error: &failure) { packed in
            let target = FileManager.default.temporaryDirectory.appendingPathComponent("dartiqo-opravy.zip")
            try? FileManager.default.removeItem(at: target)
            if (try? FileManager.default.copyItem(at: packed, to: target)) != nil { result = target }
        }
        return result
    }

    func removeAll() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// Čísla oprav podle času. Jméno začíná časem, takže abecední pořadí je i časové.
    private func ids() -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.sorted()
    }

    private func prune() {
        let all = ids()
        guard all.count > limit else { return }
        for id in all.prefix(all.count - limit) { remove(id) }
    }

    private func remove(_ id: String) {
        for name in ["\(id).json", "\(id)-after.jpg", "\(id)-before.jpg"] {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
        }
    }

    private static func write(_ picture: CGImage, to url: URL) -> Bool {
        guard let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(target, picture, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
        return CGImageDestinationFinalize(target)
    }

    private static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()
}

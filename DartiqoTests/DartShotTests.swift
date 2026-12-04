import CoreVideo
import ImageIO
import XCTest
import simd
@testable import Dartiqo

/// Oprava hodu na fotce: převod mezi fotkou a deskou, pole pod bodem a ukládání dvojic snímků z oprav.
final class DartShotTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("dart-corrections-\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private func shot(found: DartFusion.Pick? = nil, learned: [Double]? = nil) throws -> DartShot {
        let image = try XCTUnwrap(ModelFixtures.image("pair-0.png", side: BoardImage.size))
        let before = try XCTUnwrap(ModelFixtures.image("pair-0-before.png", side: BoardImage.size))
        return DartShot(image: image, reference: before, camera: [0.25, 0, 0.5, 0, 0.25, 0.5, 0, 0, 1], learned: learned, found: found, zoom: 2.75)
    }

    // MARK: Fotka a deska

    func testPhotoPointsAndBoardPointsConvertBothWays() {
        let size = Double(BoardImage.size)
        // Bull je střed pixelu 320, na fotce tedy půl pixelu za polovinou.
        let bull = DartShot.unit(.zero)
        XCTAssertEqual(bull.x, (size / 2 + 0.5) / size, accuracy: 1e-12)
        XCTAssertEqual(bull.y, (size / 2 + 0.5) / size, accuracy: 1e-12)
        let point = SIMD2(-0.61, 0.33)
        let back = DartShot.board(unit: DartShot.unit(point))
        XCTAssertEqual(back.x, point.x, accuracy: 1e-12)
        XCTAssertEqual(back.y, point.y, accuracy: 1e-12)
        // Stejný bod jako u sítě: pixel je souřadnice fotky krát strana, minus půl pixelu.
        let pixel = BoardImage.pixel(point)
        XCTAssertEqual(DartShot.unit(point).x * size - 0.5, pixel.x, accuracy: 1e-9)
        XCTAssertEqual(DartShot.unit(point).y * size - 0.5, pixel.y, accuracy: 1e-9)
    }

    func testFieldUnderThePointFollowsTheBoard() throws {
        let shot = try shot()
        XCTAssertEqual(shot.dart(at: SIMD2(0, -0.6)).label, "T20")
        XCTAssertEqual(shot.dart(at: SIMD2(0, -0.8)).label, "S20")
        XCTAssertEqual(shot.dart(at: SIMD2(0.97, 0)).label, "D6")
        XCTAssertEqual(shot.dart(at: SIMD2(0, 0.6)).label, "T3")
        XCTAssertEqual(shot.dart(at: .zero).label, "BULL")
        XCTAssertEqual(shot.dart(at: SIMD2(0, -1.1)).label, "MISS")
    }

    func testFieldUnderThePointUsesWhatTheMapLearned() throws {
        // Naučený posun o 0,05 dolů: bod nad triplem po něm leží v triplu.
        let shot = try shot(learned: [1, 0, 0, 0, 1, 0.05])
        XCTAssertEqual(shot.dart(at: SIMD2(0, -0.65)).label, "T20")
        XCTAssertEqual(try self.shot().dart(at: SIMD2(0, -0.65)).label, "S20")
    }

    func testWiresOnThePhotoSitWhereTheFieldsChange() throws {
        let mapper = try XCTUnwrap(DartShot.mapper(learned: nil))
        // Vnější drát doublu nahoře je na fotce nad bullem ve vzdálenosti jednoho poloměru.
        let top = try XCTUnwrap(mapper.imagePoint(boardX: 0, boardY: -1))
        let expected = DartShot.unit(SIMD2(0, -1))
        XCTAssertEqual(top.x, expected.x, accuracy: 1e-9)
        XCTAssertEqual(top.y, expected.y, accuracy: 1e-9)
    }

    func testBoardPictureKeepsThePixels() throws {
        let buffer = try XCTUnwrap(FrameWarp.empty(size: 4))
        CVPixelBufferLockBaseAddress(buffer, [])
        let base = try XCTUnwrap(CVPixelBufferGetBaseAddress(buffer)).assumingMemoryBound(to: UInt8.self)
        let row = CVPixelBufferGetBytesPerRow(buffer)
        for y in 0..<4 {
            for x in 0..<4 {
                let pixel = base + y * row + x * 4
                pixel[0] = 10; pixel[1] = 20; pixel[2] = 30; pixel[3] = 255
            }
        }
        // Jeden pixel vpravo nahoře je čistě červený.
        (base + 3 * 4)[0] = 0; (base + 3 * 4)[1] = 0; (base + 3 * 4)[2] = 255
        CVPixelBufferUnlockBaseAddress(buffer, [])
        let picture = try XCTUnwrap(DartShot.picture(buffer))
        XCTAssertEqual(picture.width, 4)
        XCTAssertEqual(picture.height, 4)
        var bytes = [UInt8](repeating: 0, count: 4 * 4 * 4)
        let context = try XCTUnwrap(CGContext(
            data: &bytes, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.draw(picture, in: CGRect(x: 0, y: 0, width: 4, height: 4))
        XCTAssertEqual(Array(bytes[12..<15]), [255, 0, 0])
        XCTAssertEqual(Array(bytes[0..<3]), [30, 20, 10])
    }

    // MARK: Snímky z oprav

    func testCorrectionSavesBothPicturesAndTheTipTheNetworkCanLearnFrom() throws {
        let store = TipSamples(directory: folder)
        let found = DartFusion.Pick(board: SIMD2(0.1, -0.9), source: .model, confidence: 0.42)
        let tip = SIMD2(-0.3, 0.55)
        let record = try XCTUnwrap(store.save(try shot(found: found), tip: tip, segment: 7, multiplier: 3, label: "T7", kind: .corrected))
        XCTAssertEqual(store.count, 1)
        let saved = try XCTUnwrap(store.records().first)
        XCTAssertEqual(saved, record)
        XCTAssertEqual(saved.kind, .corrected)
        XCTAssertEqual(saved.size, BoardImage.size)
        XCTAssertEqual(saved.reach, BoardImage.reach)
        // Hrot v pixelech fotky, celé číslo je střed pixelu: stejně jako značky při tréninku.
        XCTAssertEqual(saved.tip.x, BoardImage.pixel(tip).x, accuracy: 1e-9)
        XCTAssertEqual(saved.tip.y, BoardImage.pixel(tip).y, accuracy: 1e-9)
        XCTAssertEqual(saved.label, "T7")
        XCTAssertEqual(saved.segment, 7)
        XCTAssertEqual(saved.multiplier, 3)
        XCTAssertEqual(saved.zoom, 2.75)
        let was = try XCTUnwrap(saved.found)
        XCTAssertEqual(was.x, BoardImage.pixel(found.board).x, accuracy: 1e-9)
        XCTAssertEqual(was.source, "model")
        XCTAssertEqual(was.confidence, 0.42, accuracy: 1e-9)
        // Oba snímky jsou na disku ve velikosti, kterou dostává síť.
        for name in [saved.image, try XCTUnwrap(saved.reference)] {
            let source = try XCTUnwrap(CGImageSourceCreateWithURL(folder.appendingPathComponent(name) as CFURL, nil))
            let picture = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
            XCTAssertEqual(picture.width, BoardImage.size)
            XCTAssertEqual(picture.height, BoardImage.size)
        }
    }

    func testDartTheCameraMissedIsSavedWithoutAFoundTip() throws {
        let store = TipSamples(directory: folder)
        var shot = try shot()
        shot.reference = nil
        let saved = try XCTUnwrap(store.save(shot, tip: SIMD2(0, 1.2), segment: 0, multiplier: 1, label: "MISS", kind: .added))
        XCTAssertEqual(saved.kind, .added)
        XCTAssertNil(saved.found)
        XCTAssertNil(saved.reference)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent(saved.image).path))
    }

    func testOldestCorrectionsMakeRoomForNewOnes() throws {
        let store = TipSamples(directory: folder, limit: 2)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var saved: [TipSamples.Record] = []
        for index in 0..<3 {
            let record = store.save(
                try shot(), tip: SIMD2(0.1 * Double(index), 0), segment: 6, multiplier: 1, label: "S6", kind: .corrected,
                date: start.addingTimeInterval(Double(index) * 60)
            )
            saved.append(try XCTUnwrap(record))
        }
        XCTAssertEqual(store.count, 2)
        XCTAssertEqual(store.records().map(\.id), [saved[1].id, saved[2].id])
        // Po nejstarší opravě nezbyl ani snímek.
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertFalse(files.contains { $0.hasPrefix(saved[0].id) })
        XCTAssertEqual(files.count, 6)
    }

    func testCorrectionsExportAsOneFileAndCanBeDeleted() throws {
        let store = TipSamples(directory: folder)
        XCTAssertNil(store.archive())
        _ = store.save(try shot(), tip: .zero, segment: 25, multiplier: 2, label: "BULL", kind: .corrected)
        let archive = try XCTUnwrap(store.archive())
        defer { try? FileManager.default.removeItem(at: archive) }
        XCTAssertEqual(archive.pathExtension, "zip")
        let size = try XCTUnwrap(try FileManager.default.attributesOfItem(atPath: archive.path)[.size] as? Int)
        XCTAssertGreaterThan(size, 1000)
        store.removeAll()
        XCTAssertEqual(store.count, 0)
        XCTAssertTrue(store.records().isEmpty)
    }
}

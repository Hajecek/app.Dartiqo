import CoreVideo
import XCTest
import simd
@testable import Dartiqo

/// Kolik stojí jeden snímek kamery při hlídání šipek. Na tom stojí, jak rychle se šipka pozná: co se nestihne,
/// kamera zahodí, a hlídání pak vidí terč třikrát za vteřinu místo třicetkrát.
///
/// Meze jsou volné (desetinásobek toho, co vychází v ladicím sestavení), ať test nepadá na pomalém stroji.
/// Hlídá řád: práce, která patří jednou za čas, se nesmí vrátit do každého snímku.
final class VisionSpeedTests: XCTestCase {
    private let width = 1080.0, height = 1920.0, origin = (x: 220, y: 640)

    /// Mapa deska → obraz kamery pro narovnaný terč vložený do snímku beze změny velikosti.
    private var camera: [Double] {
        let scale = Double(BoardImage.size) / (2 * BoardImage.reach)
        let middle = Double(BoardImage.size) / 2 + 0.5
        return [
            scale / width, 0, (middle + Double(origin.x)) / width,
            0, scale / height, (middle + Double(origin.y)) / height,
            0, 0, 1,
        ]
    }

    /// Průměrný čas jednoho běhu v milisekundách. První běh se nepočítá.
    private func cost(runs: Int = 20, _ body: () -> Void) -> Double {
        body()
        let start = CFAbsoluteTimeGetCurrent()
        for _ in 0..<runs { body() }
        return (CFAbsoluteTimeGetCurrent() - start) / Double(runs) * 1000
    }

    private func frames() throws -> (empty: CVPixelBuffer, thrown: CVPixelBuffer) {
        let samples = try XCTUnwrap(ModelFixtures.samples("pair"), "V testech chybí ukázkové snímky.")
        let sample = try XCTUnwrap(samples.first)
        let after = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size))
        let before = try XCTUnwrap(sample.reference.flatMap { ModelFixtures.image($0, side: BoardImage.size) })
        return (
            try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: before, at: origin)),
            try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: after, at: origin))
        )
    }

    func testFrameBetweenTwoBoardFitsOnlyReadsTheGrid() throws {
        let (empty, _) = try frames()
        let analyzer = BoardFrameAnalyzer()
        analyzer.useAnchor(camera, zoom: 1, version: 1)
        let size = CGSize(width: 390, height: 390)
        var clock = 100.0
        // První snímek terč dorovná, další do `trackGap` už jen čtou jas podle hotové mapy.
        var packet = analyzer.makePacket(empty, preview: size, mode: .score, zoom: 1, time: clock)
        XCTAssertEqual(packet.luma.count, BoardGrid.size * BoardGrid.size)
        let each = cost {
            clock += 0.001
            packet = analyzer.makePacket(empty, preview: size, mode: .score, zoom: 1, time: clock)
        }
        XCTAssertEqual(packet.luma.count, BoardGrid.size * BoardGrid.size)
        XCTAssertEqual(packet.time, clock)
        XCTAssertLessThan(each, 25, "běžný snímek má být hotový dřív, než přijde další")
    }

    func testBoardIsFittedAgainOnlyAfterAPause() throws {
        let (empty, _) = try frames()
        let analyzer = BoardFrameAnalyzer()
        analyzer.useAnchor(camera, zoom: 1, version: 1)
        let size = CGSize(width: 390, height: 390)
        var clock = 100.0
        _ = analyzer.makePacket(empty, preview: size, mode: .score, zoom: 1, time: clock)
        let fit = cost(runs: 3) {
            clock += 10
            _ = analyzer.makePacket(empty, preview: size, mode: .score, zoom: 1, time: clock)
        }
        // Dvacet snímků těsně po sobě: žádný z nich terč nedorovnává, takže dohromady stojí míň než jedno dorovnání.
        let burst = cost(runs: 1) {
            for _ in 0..<20 {
                clock += 0.001
                _ = analyzer.makePacket(empty, preview: size, mode: .score, zoom: 1, time: clock)
            }
        }
        XCTAssertLessThan(burst, max(fit, 25) * 4)
    }

    func testWatchingOneFrameIsCheapAndTheDartLatchesOnTime() throws {
        let (empty, thrown) = try frames()
        let map = camera
        let sampler = BoardGrid.Sampler()
        func grid(_ buffer: CVPixelBuffer) throws -> [UInt8] {
            CVPixelBufferLockBaseAddress(buffer, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
            let base = try XCTUnwrap(CVPixelBufferGetBaseAddressOfPlane(buffer, 0)).assumingMemoryBound(to: UInt8.self)
            return sampler.sample(
                base, width: CVPixelBufferGetWidthOfPlane(buffer, 0), height: CVPixelBufferGetHeightOfPlane(buffer, 0),
                rowBytes: CVPixelBufferGetBytesPerRowOfPlane(buffer, 0), camera: map
            )
        }
        let before = try grid(empty), after = try grid(thrown)
        XCTAssertEqual(before.count, BoardGrid.size * BoardGrid.size)

        var watch = DartWatch()
        let aspect = width / height
        func ingest(_ luma: [UInt8]) -> NormPoint? {
            watch.ingest(
                luma: luma, width: BoardGrid.size, height: BoardGrid.size, center: NormPoint(x: 0.5, y: 0.5),
                region: BoardGrid.mask, tolerant: true,
                toward: BoardGrid.towardTip(camera: map, aspect: aspect, zoom: 1, droop: BoardGrid.defaultDroop),
                hiddenTip: BoardGrid.hiddenTip(camera: map, aspect: aspect, zoom: 1),
                map: map, accept: { simd_length(BoardGrid.board($0)) <= BoardGrid.watched }
            )
        }
        for _ in 0..<5 { XCTAssertNil(ingest(before)) }
        XCTAssertFalse(watch.phaseIsSettling)
        XCTAssertLessThan(cost { _ = ingest(before) }, 15, "prázdný terč")

        // Skutečná šipka z ukázkových snímků: zapíše se čtvrtým snímkem.
        var found: NormPoint?
        var count = 0
        let start = CFAbsoluteTimeGetCurrent()
        while found == nil, count < 20 {
            found = ingest(after)
            count += 1
        }
        let each = (CFAbsoluteTimeGetCurrent() - start) / Double(count) * 1000
        XCTAssertNotNil(found)
        XCTAssertEqual(count, DartWatch.steadyFrames)
        XCTAssertLessThan(each, 15, "terč se šipkou")
    }
}

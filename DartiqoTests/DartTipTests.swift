import CoreVideo
import XCTest
import simd
@testable import Dartiqo

/// Hroty šipek ze sítě: narovnání obrazu, čtení výstupu sítě a výběr hrotu nové šipky.
final class DartTipTests: XCTestCase {
    // MARK: Narovnaný obraz terče

    func testBoardImagePixelsAndBoardPointsConvertBothWays() {
        let middle = Double(BoardImage.size) / 2
        XCTAssertEqual(BoardImage.pixel(.zero), SIMD2(middle, middle))
        XCTAssertEqual(BoardImage.board(SIMD2(middle, middle)), .zero)
        // Pravý okraj obrazu je `reach` poloměrů od bullu.
        XCTAssertEqual(BoardImage.board(SIMD2(Double(BoardImage.size), middle)).x, BoardImage.reach, accuracy: 1e-9)
        let point = SIMD2(0.42, -0.77)
        let back = BoardImage.board(BoardImage.pixel(point))
        XCTAssertEqual(back.x, point.x, accuracy: 1e-9)
        XCTAssertEqual(back.y, point.y, accuracy: 1e-9)
    }

    func testBoardImageStraightensTheFrameThroughTheMap() {
        // Snímek na výšku, terč kulatý: poloměr doublu je čtvrtina šířky.
        let width = 360, height = 640
        let aspect = Double(width) / Double(height)
        let camera: [Double] = [0.25, 0, 0.5, 0, 0.25 * aspect, 0.5, 0, 0, 1]
        let mark = SIMD2(0.5, -0.3)
        var luma = [UInt8](repeating: 60, count: width * height)
        var chroma = [UInt8](repeating: 128, count: (width / 2) * (height / 2) * 2)
        for y in 0..<height {
            for x in 0..<width {
                let board = SIMD2((Double(x) / Double(width) - 0.5) / 0.25, (Double(y) / Double(height) - 0.5) / (0.25 * aspect))
                guard simd_distance(board, mark) < 0.08 else { continue }
                luma[y * width + x] = 150
                chroma[(y / 2) * (width / 2) * 2 + (x / 2) * 2 + 1] = 220
            }
        }
        var output = [UInt8](repeating: 7, count: BoardImage.size * BoardImage.size * 4)
        luma.withUnsafeBufferPointer { lumaPointer in
            chroma.withUnsafeBufferPointer { chromaPointer in
                let planes = FrameWarp.Planes(
                    luma: lumaPointer.baseAddress!, lumaRowBytes: width, width: width, height: height,
                    chroma: chromaPointer.baseAddress!, chromaRowBytes: (width / 2) * 2, chromaWidth: width / 2, chromaHeight: height / 2
                )
                output.withUnsafeMutableBufferPointer { target in
                    BoardImage.render(planes, camera: camera, into: target.baseAddress!, rowBytes: BoardImage.size * 4)
                }
            }
        }
        func bgr(_ board: SIMD2<Double>) -> (b: Int, g: Int, r: Int) {
            let pixel = BoardImage.pixel(board)
            let index = (Int(pixel.y) * BoardImage.size + Int(pixel.x)) * 4
            return (Int(output[index]), Int(output[index + 1]), Int(output[index + 2]))
        }
        // Značka je tam, kam ji mapa posílá, a je červená (vysoké Cr).
        let red = bgr(mark)
        XCTAssertGreaterThan(red.r, 240)
        XCTAssertLessThan(red.g, 130)
        // Jinde na terči šedá bez barvy.
        let gray = bgr(SIMD2(-0.5, 0.3))
        XCTAssertEqual(gray.r, 60, accuracy: 2)
        XCTAssertEqual(gray.g, 60, accuracy: 2)
        XCTAssertEqual(gray.b, 60, accuracy: 2)
        // Za fyzickým okrajem terče je černo, i když tam snímek něco má.
        let outside = bgr(SIMD2(-1.3, -1.3))
        XCTAssertEqual(outside.r + outside.g + outside.b, 0)
        // Uvnitř okraje, ale mimo snímek (terč širší než obraz): taky černo, žádné čtení mimo paměť.
        let wide: [Double] = [0.6, 0, 0.5, 0, 0.6 * aspect, 0.5, 0, 0, 1]
        luma.withUnsafeBufferPointer { lumaPointer in
            chroma.withUnsafeBufferPointer { chromaPointer in
                let planes = FrameWarp.Planes(
                    luma: lumaPointer.baseAddress!, lumaRowBytes: width, width: width, height: height,
                    chroma: chromaPointer.baseAddress!, chromaRowBytes: (width / 2) * 2, chromaWidth: width / 2, chromaHeight: height / 2
                )
                output.withUnsafeMutableBufferPointer { target in
                    BoardImage.render(planes, camera: wide, into: target.baseAddress!, rowBytes: BoardImage.size * 4)
                }
            }
        }
        let clipped = bgr(SIMD2(1.2, 0))
        XCTAssertEqual(clipped.r + clipped.g + clipped.b, 0)
    }

    // MARK: Výstup sítě

    func testDecodeTurnsHeatAndOffsetsIntoBoardPoints() {
        let cells = BoardImage.size / DartTipModel.stride
        var heat = [Float](repeating: 0, count: cells * cells)
        var offset = [Float](repeating: 0, count: 2 * cells * cells)
        let strong = 40 * cells + 100
        heat[strong] = 0.9
        offset[strong] = 0.5
        offset[cells * cells + strong] = 0.25
        // Svah kolem vrcholu je nad prahem, ale hrot to není.
        heat[strong + 1] = 0.7
        heat[strong - cells] = 0.5
        let weak = 80 * cells + 80
        heat[weak] = 0.2
        let middle = 120 * cells + 30
        heat[middle] = 0.6

        let found = DartTipModel.decode(heat: heat, offset: offset, cells: cells, threshold: 0.35)
        XCTAssertEqual(found.count, 2)
        XCTAssertEqual(found[0].confidence, 0.9, accuracy: 1e-6)
        let expected = BoardImage.board(SIMD2(100.5 * 4, 40.25 * 4))
        XCTAssertEqual(found[0].board.x, expected.x, accuracy: 1e-9)
        XCTAssertEqual(found[0].board.y, expected.y, accuracy: 1e-9)
        XCTAssertEqual(found[1].confidence, 0.6, accuracy: 1e-6)
        XCTAssertTrue(DartTipModel.decode(heat: heat, offset: [], cells: cells).isEmpty)
    }

    func testTwoEquallyStrongNeighbouringCellsAreOneTip() {
        let cells = BoardImage.size / DartTipModel.stride
        var heat = [Float](repeating: 0, count: cells * cells)
        let offset = [Float](repeating: 0, count: 2 * cells * cells)
        heat[50 * cells + 60] = 0.8
        heat[50 * cells + 61] = 0.8
        heat[51 * cells + 61] = 0.8
        // O dvě buňky dál už je to jiný hrot (šipky těsně u sebe).
        heat[50 * cells + 63] = 0.75
        heat[0] = 0.9
        heat[cells * cells - 1] = 0.5

        let found = DartTipModel.decode(heat: heat, offset: offset, cells: cells, threshold: 0.35)
        XCTAssertEqual(found.map(\.confidence).map { ($0 * 100).rounded() }, [90, 80, 75, 50])
        XCTAssertEqual(found[1].board, BoardImage.board(SIMD2(60 * 4, 50 * 4)))
    }

    // MARK: Výběr hrotu nové šipky

    private func column(from start: SIMD2<Double>, length: Double) -> [SIMD2<Double>] {
        stride(from: 0.0, through: length, by: 0.0135).map { start + SIMD2(0, -$0) }
    }

    func testModelTipNextToTheNewBlobWins() {
        // Skvrna šipky míří nahoru od hrotu; tvar hrot odhadl o 25 mm vedle.
        let tip = SIMD2(0.30, -0.60)
        let blob = column(from: tip + SIMD2(0, -0.03), length: 0.4)
        let pick = DartFusion.pick(
            shape: tip + SIMD2(0.02, -0.15), blob: blob, known: [],
            candidates: [TipCandidate(board: tip, confidence: 0.8)]
        )
        XCTAssertEqual(pick.source, .model)
        XCTAssertEqual(pick.board, tip)
        XCTAssertEqual(pick.confidence, 0.8)
    }

    func testTipOfAnEarlierDartIsNotTakenForTheNewOne() {
        let earlier = SIMD2(0.30, -0.60)
        let shape = SIMD2(0.33, -0.58)
        // Síť vidí jen dřívější šipku (nová má hrot zakrytý). Její hrot leží hned u nové skvrny.
        let pick = DartFusion.pick(
            shape: shape, blob: column(from: shape, length: 0.3), known: [earlier],
            candidates: [TipCandidate(board: earlier + SIMD2(0.004, 0.003), confidence: 0.9)]
        )
        XCTAssertEqual(pick.source, .shape)
        XCTAssertEqual(pick.board, shape)
    }

    func testSecondDartNextToTheFirstGetsItsOwnTip() {
        let earlier = SIMD2(0.0, -0.605)
        let new = SIMD2(0.05, -0.61)
        let pick = DartFusion.pick(
            shape: new + SIMD2(0, -0.05), blob: column(from: new + SIMD2(0, -0.02), length: 0.35), known: [earlier],
            candidates: [
                TipCandidate(board: earlier + SIMD2(0.003, 0), confidence: 0.95),
                TipCandidate(board: new, confidence: 0.7)
            ]
        )
        XCTAssertEqual(pick.source, .model)
        XCTAssertEqual(pick.board, new)
    }

    func testModelTipFarFromTheBlobIsIgnored() {
        let shape = SIMD2(-0.4, 0.2)
        let pick = DartFusion.pick(
            shape: shape, blob: column(from: shape, length: 0.3), known: [],
            candidates: [TipCandidate(board: SIMD2(0.5, 0.5), confidence: 0.99)]
        )
        XCTAssertEqual(pick.source, .shape)
        XCTAssertEqual(pick.board, shape)
    }

    func testWithoutModelTipsTheShapeEstimateStays() {
        let shape = SIMD2(0.1, 0.1)
        let pick = DartFusion.pick(shape: shape, blob: [], known: [], candidates: [])
        XCTAssertEqual(pick, DartFusion.Pick(board: shape, source: .shape, confidence: 0))
    }

    func testMostConfidentTipNearTheBlobWins() {
        let shape = SIMD2(0.2, 0.2)
        let pick = DartFusion.pick(
            shape: shape, blob: column(from: shape, length: 0.3), known: [],
            candidates: [
                TipCandidate(board: shape + SIMD2(0.03, 0), confidence: 0.5),
                TipCandidate(board: shape + SIMD2(-0.01, 0.02), confidence: 0.85)
            ]
        )
        XCTAssertEqual(pick.board, shape + SIMD2(-0.01, 0.02))
    }

    func testConfirmedDartKeepsTheTipFromTheModel() throws {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        var thrown = empty
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        for _ in 0..<4 { _ = watch.ingest(luma: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }) }
        var accepted: NormPoint?
        for _ in 0..<6 {
            accepted = watch.ingest(luma: thrown, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }) ?? accepted
        }
        let shape = try XCTUnwrap(accepted)
        XCTAssertEqual(watch.latched, shape)
        XCTAssertFalse(watch.latchedMembers.isEmpty)
        let fused = NormPoint(x: shape.x + 0.01, y: shape.y + 0.02)
        watch.confirm(at: fused)
        XCTAssertEqual(watch.known, [fused])
        XCTAssertNil(watch.latched)
    }

    // MARK: Síť v aplikaci

    /// Síť přibalená v aplikaci musí na ukázkových snímcích najít stejné hroty jako při tréninku.
    /// Ukázky (narovnané snímky z DeepDarts) a očekávané body vyrábí `Tools/DartVision/export.py`.
    func testFastPathIsTrustedOnlyWhenItAgreesWithTheProcessor() {
        let expected = VisionNetwork.Output(heat: [0, 0.2, 0.9, 0.1], offset: [0.5, 0.25, 0.75, 0.4, 0.6, 0.1, 0.9, 0.3])
        var rounded = expected
        rounded.heat[2] = 0.895
        rounded.offset[3] = 0.41
        XCTAssertTrue(VisionNetwork.agree(expected, rounded))
        // Rychlá cesta vrátila samé nuly (tak to dopadá v simulátoru).
        let zeros = VisionNetwork.Output(heat: [0, 0, 0, 0], offset: [Float](repeating: 0, count: 8))
        XCTAssertFalse(VisionNetwork.agree(expected, zeros))
        var broken = expected
        broken.offset[0] = .nan
        XCTAssertFalse(VisionNetwork.agree(expected, broken))
        XCTAssertFalse(VisionNetwork.agree(expected, VisionNetwork.Output(heat: [0, 0.2], offset: expected.offset)))
        XCTAssertFalse(VisionNetwork.agree(VisionNetwork.Output(heat: [], offset: []), VisionNetwork.Output(heat: [], offset: [])))
    }

    func testProbeImageIsNotFlat() throws {
        let image = try XCTUnwrap(VisionNetwork.probe(side: 64))
        CVPixelBufferLockBaseAddress(image, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(image, .readOnly) }
        let base = try XCTUnwrap(CVPixelBufferGetBaseAddress(image)).assumingMemoryBound(to: UInt8.self)
        let rowBytes = CVPixelBufferGetBytesPerRow(image)
        var seen = Set<UInt32>()
        for row in stride(from: 0, to: 64, by: 4) {
            for column in stride(from: 0, to: 64, by: 4) {
                let pixel = base + row * rowBytes + column * 4
                seen.insert(UInt32(pixel[0]) << 16 | UInt32(pixel[1]) << 8 | UInt32(pixel[2]))
            }
        }
        XCTAssertGreaterThan(seen.count, 100)
    }

    func testMissingModelIsNotAvailable() {
        let missing = DartTipModel(named: "NoSuchModel")
        XCTAssertFalse(missing.isAvailable)
        missing.prepare()
        XCTAssertNil(FrameWarp.empty(size: BoardImage.size).flatMap { missing.tips(inBoardImage: $0) })
    }

    func testBundledModelFindsTheSameTipsAsInTraining() throws {
        let model = DartTipModel.shared
        try XCTSkipUnless(model.isAvailable, "Síť na hroty v aplikaci není.")
        let samples = try XCTUnwrap(ModelFixtures.samples("tips"), "V testech chybí ukázkové snímky.")
        XCTAssertFalse(samples.isEmpty)
        var compared = 0
        for sample in samples {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size), sample.image)
            let found = try XCTUnwrap(model.tips(inBoardImage: image), sample.image)
            // Body těsně u prahu můžou po zaokrouhlení vyjít pod ním, ty se neporovnávají.
            let expected = sample.points.filter { $0.confidence >= Double(DartTipModel.threshold) + 0.05 }
            for point in expected {
                let board = BoardImage.board(SIMD2(point.x, point.y))
                let nearest = found.map { simd_distance($0.board, board) }.min() ?? .infinity
                // Do 2 pixelů (1,4 mm): rozdíl mezi výpočtem v šestnácti a dvaatřiceti bitech.
                XCTAssertLessThan(nearest, 2 / (Double(BoardImage.size) / (2 * BoardImage.reach)), "\(sample.image) \(point)")
                compared += 1
            }
            XCTAssertLessThanOrEqual(found.count, sample.points.count + 1, sample.image)
        }
        XCTAssertGreaterThan(compared, 0, "Ukázky nemají žádný jistý hrot, test by nic nehlídal.")
    }

    /// Celá cesta jako v zápase: snímek kamery v YCbCr, narovnání terče podle mapy, síť, body na desce.
    func testTipsComeOutOfACameraFrameWhereTheyAreOnTheBoard() throws {
        let model = DartTipModel.shared
        try XCTSkipUnless(model.isAvailable, "Síť na hroty v aplikaci není.")
        let samples = try XCTUnwrap(ModelFixtures.samples("tips"), "V testech chybí ukázkové snímky.")
        let width = 720.0, height = 1280.0, origin = (x: 40, y: 300)
        // Narovnaný terč leží ve snímku kamery beze změny velikosti, takže mapa deska → obraz je jen posun a měřítko.
        let scale = Double(BoardImage.size) / (2 * BoardImage.reach)
        let middle = Double(BoardImage.size) / 2 + 0.5
        let camera = [
            scale / width, 0, (middle + Double(origin.x)) / width,
            0, scale / height, (middle + Double(origin.y)) / height,
            0, 0, 1,
        ]
        var compared = 0
        for sample in samples {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size), sample.image)
            let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: image, at: origin))
            let found = try XCTUnwrap(model.tips(in: frame, camera: camera), sample.image)
            // Barva má ve snímku kamery poloviční rozlišení, jistota se tím trochu hne: porovnávají se jen jasné hroty.
            for point in sample.points where point.confidence >= Double(DartTipModel.threshold) + 0.2 {
                let board = BoardImage.board(SIMD2(point.x, point.y))
                let nearest = found.map { simd_distance($0.board, board) }.min() ?? .infinity
                XCTAssertLessThan(nearest, 2 / scale, "\(sample.image) \(point)")
                compared += 1
            }
        }
        XCTAssertGreaterThan(compared, 0, "Ukázky nemají žádný jasný hrot, test by nic nehlídal.")
    }
}

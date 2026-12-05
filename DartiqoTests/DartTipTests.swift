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

    func testTipFarFromTheFlightIsTheImpact() {
        // Pohled z boku: ve skvrně je jen letka v jednoduché dvacítce, hrot vězí o 9 cm dál v trojité čtyřce.
        let flight = SIMD2(0.12, -0.80)
        let tip = SIMD2(0.49, -0.36)
        let pick = DartFusion.pick(
            shape: flight + SIMD2(0.01, 0.06), blob: column(from: flight, length: 0.12),
            candidates: [TipCandidate(board: tip, confidence: 0.8)]
        )
        XCTAssertEqual(pick.source, .model)
        XCTAssertEqual(pick.board, tip)
        XCTAssertTrue(pick.sure)
        XCTAssertEqual(BoardGeometry.hit(x: pick.board.x, y: pick.board.y), Dart(4, 3))
    }

    func testTipFurtherThanADartIsLongIsIgnored() {
        let shape = SIMD2(-0.6, 0.5)
        let pick = DartFusion.pick(
            shape: shape, blob: column(from: shape, length: 0.2),
            candidates: [TipCandidate(board: SIMD2(0.6, -0.6), confidence: 0.99)]
        )
        XCTAssertEqual(pick.source, .shape)
        XCTAssertEqual(pick.board, shape)
        XCTAssertFalse(pick.sure)
    }

    func testWithoutModelTipsTheShapeEstimateStays() {
        let shape = SIMD2(0.1, 0.1)
        let pick = DartFusion.pick(shape: shape, blob: [], candidates: [])
        XCTAssertEqual(pick, DartFusion.Pick(board: shape, source: .shape, confidence: 0))
    }

    func testMostConfidentNewTipWins() {
        let shape = SIMD2(0.2, 0.2)
        let pick = DartFusion.pick(
            shape: shape, blob: column(from: shape, length: 0.3),
            candidates: [
                TipCandidate(board: shape + SIMD2(0.03, 0), confidence: 0.5),
                TipCandidate(board: shape + SIMD2(-0.3, 0.2), confidence: 0.85)
            ]
        )
        XCTAssertEqual(pick.board, shape + SIMD2(-0.3, 0.2))
    }

    func testWeakTipIsTakenButNotTrusted() {
        let shape = SIMD2(0.2, 0.2)
        let weak = TipCandidate(board: shape + SIMD2(0.1, 0.1), confidence: Double(DartTipModel.threshold) - 0.1)
        let pick = DartFusion.pick(shape: shape, blob: column(from: shape, length: 0.3), candidates: [weak])
        XCTAssertEqual(pick.source, .model)
        XCTAssertEqual(pick.board, weak.board)
        XCTAssertFalse(pick.sure)
    }

    // MARK: Hlídání terče

    private let emptyBoard = [UInt8](repeating: 20, count: 32 * 32)

    private func feed(_ watch: inout DartWatch, _ luma: [UInt8], times: Int, watching: Bool = true) -> NormPoint? {
        var result: NormPoint?
        for _ in 0..<times {
            result = watch.ingest(
                luma: luma, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), watching: watching, accept: { _ in true }
            ) ?? result
        }
        return result
    }

    /// Ruka přes čtvrtinu terče.
    private var handAtTheBoard: [UInt8] {
        var hand = emptyBoard
        for y in 0..<16 { for x in 0..<16 { hand[y * 32 + x] = 220 } }
        return hand
    }

    func testDartThrownBeforeThePlayersTurnIsScoredWhenTheTurnStarts() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        let serial = watch.referenceSerial
        // Na řadě je soupeř, hráč ale hodí o chvilku dřív. Kamera nic nezapíše a prázdný terč si nechá.
        XCTAssertNil(feed(&watch, thrown, times: 12, watching: false))
        XCTAssertNil(watch.latched)
        XCTAssertEqual(watch.referenceSerial, serial)
        // Mezitím skončilo soupeřovo kolo. Kamera v něm nic nezapsala, prázdný terč proto platí dál.
        watch.endVisit()
        XCTAssertEqual(watch.referenceSerial, serial)
        // Hráč přijde na řadu: šipka v terči je proti prázdnému terči pořád vidět a zapíše se.
        let shape = try XCTUnwrap(feed(&watch, thrown, times: DartWatch.steadyFrames))
        XCTAssertEqual(watch.latched, shape)
    }

    func testEmptyBoardIsTakenWhileThePlayerWaitsForTheTurn() throws {
        var watch = DartWatch()
        // Kamera běží i během soupeřova kola: prázdný terč si vezme předem.
        XCTAssertNil(feed(&watch, emptyBoard, times: 4, watching: false))
        XCTAssertFalse(watch.phaseIsSettling)
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        // První šipka kola se zapíše hned, jak chvíli drží, bez čekání na nový prázdný terč.
        XCTAssertNotNil(feed(&watch, thrown, times: DartWatch.steadyFrames))
    }

    func testNewVisitKeepsTheBoardAndScoresADartBesideTheOldOnes() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, thrown, times: 6))
        watch.confirm()
        XCTAssertEqual(watch.known.count, 1)
        // Kolo skončilo (třeba přehozem první šipkou): do dalšího se šipka nepočítá, v terči ale zatím zůstává.
        watch.endVisit()
        XCTAssertTrue(watch.known.isEmpty)
        XCTAssertNil(feed(&watch, thrown, times: 8, watching: false))
        XCTAssertFalse(watch.phaseIsSettling)
        // Stará šipka je součást prázdného terče, nová vedle ní se zapíše. Dokud stará v terči vězí, čeká se,
        // že ji někdo vytáhne: nová proto musí držet déle.
        var second = thrown
        for y in 18...26 { second[y * 32 + 8] = 200 }
        XCTAssertNil(feed(&watch, thrown, times: 3))
        XCTAssertNil(feed(&watch, second, times: DartWatch.patientFrames - 1))
        XCTAssertNotNil(feed(&watch, second, times: 1))
        XCTAssertTrue(watch.latchedPatient)
    }

    func testConfirmedDartKeepsTheTipFromTheModel() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        let shape = try XCTUnwrap(feed(&watch, thrown, times: 6))
        XCTAssertEqual(watch.latched, shape)
        XCTAssertFalse(watch.latchedMembers.isEmpty)
        let fused = NormPoint(x: shape.x + 0.3, y: shape.y + 0.2)
        watch.confirm(at: fused)
        XCTAssertEqual(watch.known, [fused])
        XCTAssertNil(watch.latched)
    }

    func testDartPulledOutAfterTheVisitIsNotANewDart() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, thrown, times: 6))
        watch.confirm()
        watch.endVisit()
        XCTAssertNil(feed(&watch, thrown, times: 8, watching: false))
        // Hráč šipku vytáhne tak, že to kamera jako velký pohyb nezachytí. V terči teď chybí: nová šipka to není.
        XCTAssertNil(feed(&watch, emptyBoard, times: 8))
        XCTAssertNil(watch.latched)
        // Stopa vytažené šipky už neplatí: další šipka do stejného místa se zapíše jako každá jiná.
        XCTAssertNotNil(feed(&watch, thrown, times: DartWatch.steadyFrames))
        XCTAssertFalse(watch.latchedPatient)
    }

    func testDartThatLandsWhileTheFirstIsBeingScoredIsCounted() throws {
        var watch = DartWatch()
        var first = emptyBoard
        for y in 4...12 { first[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, first, times: DartWatch.steadyFrames))
        // Síť teprve hledá hrot první šipky a druhá už dopadla.
        var both = first
        for y in 18...26 { both[y * 32 + 8] = 200 }
        XCTAssertNil(feed(&watch, both, times: 3))
        watch.confirm()
        XCTAssertEqual(watch.known.count, 1)
        // Prázdným terčem je snímek, ve kterém se první šipka poznala. Druhá v něm není: zapíše se hned potom.
        let tip = try XCTUnwrap(feed(&watch, both, times: DartWatch.steadyFrames))
        XCTAssertEqual(tip.x, 8.5 / 32, accuracy: 0.05)
        XCTAssertGreaterThan(tip.y, 17.0 / 32)
        XCTAssertFalse(watch.latchedPatient)
    }

    func testDartThrownWhileAHandWasAtTheBoardIsScoredCarefully() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 18...26 { thrown[y * 32 + 24] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        let serial = watch.referenceSerial
        XCTAssertNil(feed(&watch, handAtTheBoard, times: 3))
        XCTAssertTrue(watch.disturbed)
        // Ruka je pryč a v terči vězí šipka. Prázdný terč zůstal ten z doby před rukou, takže je vidět.
        XCTAssertNil(feed(&watch, thrown, times: 4))
        XCTAssertFalse(watch.disturbed)
        XCTAssertEqual(watch.referenceSerial, serial)
        var tip: NormPoint?
        for _ in 0..<DartWatch.patientFrames where tip == nil { tip = feed(&watch, thrown, times: 1) }
        XCTAssertEqual(try XCTUnwrap(tip).x, 24.5 / 32, accuracy: 0.05)
        // Hned po ruce u terče musí hrot potvrdit síť: ruka ani stín hrot nemají.
        XCTAssertTrue(watch.latchedPatient)
    }

    func testThingTheNetworkDidNotTakeForADartDoesNotSlowTheNextDart() throws {
        var watch = DartWatch()
        var shadow = emptyBoard
        for y in 18...26 { shadow[y * 32 + 24] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        _ = feed(&watch, handAtTheBoard, times: 3)
        XCTAssertNotNil(feed(&watch, shadow, times: 4 + DartWatch.patientFrames))
        // Síť v tom hrot nenašla: šipka to není, nikdo ji vytahovat nebude.
        watch.reject(dart: false)
        // Hlídání se k tomu nevrací a další šipku pozná stejně rychle jako jindy.
        XCTAssertNil(feed(&watch, shadow, times: 20))
        var thrown = shadow
        for y in 4...12 { thrown[y * 32 + 8] = 200 }
        XCTAssertNotNil(feed(&watch, thrown, times: DartWatch.steadyFrames))
        XCTAssertFalse(watch.latchedPatient)
    }

    func testDartIsScoredByTimeWhenFramesComeSlowlyOrFast() throws {
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        /// Za jak dlouho po dopadu se šipka pozná při daném odstupu snímků.
        func delay(step: Double) throws -> Double {
            var watch = DartWatch()
            var time = 50.0
            func next(_ luma: [UInt8]) -> NormPoint? {
                time += step
                return watch.ingest(
                    luma: luma, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), time: time, accept: { _ in true }
                )
            }
            for _ in 0..<Int((1 / step).rounded(.up)) { XCTAssertNil(next(emptyBoard)) }
            XCTAssertFalse(watch.phaseIsSettling, "odstup \(step)")
            let landed = time + step
            for _ in 0..<200 where next(thrown) != nil { return time - landed }
            XCTFail("šipka se nepoznala, odstup \(step)")
            return .infinity
        }
        // Rychlá kamera: šipka musí chvíli držet, pár snímků nestačí.
        let fast = try delay(step: 1.0 / 60)
        XCTAssertGreaterThanOrEqual(fast, DartWatch.steadyTime - 0.02)
        XCTAssertLessThan(fast, DartWatch.steadyTime + 0.05)
        // Pomalé snímky: rozhoduje počet snímků, déle se nečeká.
        let slow = try delay(step: 0.25)
        XCTAssertEqual(slow, 0.75, accuracy: 0.01)
    }

    func testPulledOutDartsAreNotScoredAgain() throws {
        var watch = DartWatch()
        var first = emptyBoard
        for y in 4...12 { first[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, first, times: 6))
        watch.confirm()
        XCTAssertNil(feed(&watch, first, times: 4))
        XCTAssertNil(feed(&watch, handAtTheBoard, times: 2))
        // Šipka je venku, terč je zase prázdný: nic nového.
        XCTAssertNil(feed(&watch, emptyBoard, times: 24))
        XCTAssertNil(watch.latched)
        XCTAssertFalse(watch.disturbed)
        // Hráč mezitím došel zpátky na čáru: další šipka se zapíše jako vždycky.
        var second = emptyBoard
        for y in 18...26 { second[y * 32 + 8] = 200 }
        XCTAssertNotNil(feed(&watch, second, times: DartWatch.steadyFrames))
        XCTAssertFalse(watch.latchedPatient)
    }

    func testDartTakenBackIsNotScoredAgainAfterTheBoardIsComparedWithTheVisitStart() throws {
        var watch = DartWatch()
        var first = emptyBoard
        for y in 4...12 { first[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, first, times: 6))
        watch.confirm()
        var both = first
        for y in 18...26 { both[y * 32 + 8] = 200 }
        XCTAssertNil(feed(&watch, first, times: 4))
        XCTAssertNotNil(feed(&watch, both, times: 6))
        watch.confirm()
        // Hráč druhou šipku vrátí (Zpět). V terči zůstává.
        watch.undo(steps: 1)
        XCTAssertNil(feed(&watch, both, times: 8))
        // Před terčem někdo projde. Terč se vrátí k prázdnému terči kola, vrácená šipka se ale znovu nezapíše.
        var hand = emptyBoard
        for y in 0..<16 { for x in 16..<32 { hand[y * 32 + x] = 220 } }
        XCTAssertNil(feed(&watch, hand, times: 2))
        XCTAssertNil(feed(&watch, both, times: 12))
        XCTAssertNil(watch.latched)
    }

    func testDartAddedByHandIsKnownAndNotCountedAgain() throws {
        var watch = DartWatch()
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        _ = feed(&watch, emptyBoard, times: 4)
        let serial = watch.referenceSerial
        // Šipka je v terči, ale kamera ji ještě nezapsala. Hráč ji přidá sám.
        XCTAssertNil(feed(&watch, thrown, times: 2))
        let tip = NormPoint(x: 0.5, y: 0.4)
        watch.add(at: tip)
        XCTAssertEqual(watch.known, [tip])
        XCTAssertNil(watch.latched)
        // Stejná šipka se už nezapíše: nový prázdný terč ji má v sobě.
        XCTAssertNil(feed(&watch, thrown, times: 8))
        XCTAssertGreaterThan(watch.referenceSerial, serial)
        XCTAssertEqual(watch.known, [tip])
        // Další šipku kamera pozná jako dřív.
        var second = thrown
        for y in 18...26 { second[y * 32 + 8] = 200 }
        XCTAssertNotNil(feed(&watch, second, times: 6))
    }

    func testEveryNewEmptyBoardGetsItsOwnSerial() throws {
        var watch = DartWatch()
        let start = watch.referenceSerial
        _ = feed(&watch, emptyBoard, times: 4)
        let first = watch.referenceSerial
        XCTAssertGreaterThan(first, start)
        // Klid: prázdný terč zůstává, obraz pro síť se nebere znovu.
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertEqual(watch.referenceSerial, first)
        var thrown = emptyBoard
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        XCTAssertNotNil(feed(&watch, thrown, times: 6))
        // Šipka čeká na zápis: síť ji porovnává s terčem, který platil před ní.
        XCTAssertEqual(watch.referenceSerial, first)
        // Zapsaná šipka: prázdným terčem je hned snímek s ní, další šipka se hledá proti němu.
        watch.confirm()
        let second = watch.referenceSerial
        XCTAssertGreaterThan(second, first)
        _ = feed(&watch, thrown, times: 5)
        XCTAssertEqual(watch.referenceSerial, second)
        // Zpět: šipka v terči zůstává, prázdný terč platí dál.
        watch.undo(steps: 1)
        XCTAssertEqual(watch.referenceSerial, second)
        // Vytažená šipka: síť potřebuje obraz bez ní.
        _ = feed(&watch, emptyBoard, times: 8)
        let third = watch.referenceSerial
        XCTAssertGreaterThan(third, second)
        watch.retake()
        let fourth = watch.referenceSerial
        XCTAssertGreaterThan(fourth, third)
        watch.reset()
        XCTAssertGreaterThan(watch.referenceSerial, fourth)
    }

    func testNewDartIsSeenEvenWhenItsBlobEndsOnAnEarlierTip() throws {
        var first = emptyBoard
        for y in 4...12 { first[y * 32 + 8] = 200 }
        var second = first
        for y in 16...24 { second[y * 32 + 22] = 200 }
        // Kde tvar skvrny odhadne hrot druhé šipky.
        var dry = DartWatch()
        _ = feed(&dry, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&dry, first, times: 6))
        dry.confirm()
        _ = feed(&dry, first, times: 5)
        let shape = try XCTUnwrap(feed(&dry, second, times: 6))

        // Hrot první šipky našla síť přesně tam (z boku leží hrot daleko od letky). Druhá šipka se přesto zapíše.
        var watch = DartWatch()
        _ = feed(&watch, emptyBoard, times: 4)
        XCTAssertNotNil(feed(&watch, first, times: 6))
        watch.confirm(at: shape)
        _ = feed(&watch, first, times: 5)
        XCTAssertEqual(feed(&watch, second, times: 6), shape)
    }

    func testReferenceImageBelongsToOneEmptyBoard() throws {
        let reference = BoardReference()
        XCTAssertNil(reference.image(for: 0))
        let image = try XCTUnwrap(VisionNetwork.probe(side: BoardImage.size))
        let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: 720, height: 1280, placing: image, at: (x: 40, y: 300)))
        let camera = [0.3, 0, 0.5, 0, 0.17, 0.5, 0, 0, 1]
        reference.request(3)
        XCTAssertTrue(reference.isRequested(3))
        XCTAssertFalse(reference.isRequested(4))
        reference.render(frame, camera: camera, serial: 3)
        let third = try XCTUnwrap(reference.image(for: 3))
        // Síť nesmí dostat obraz jiného prázdného terče, než proti kterému se šipka našla.
        XCTAssertNil(reference.image(for: 4))
        // Opožděný snímek k témuž terči obraz nepřepíše.
        reference.render(frame, camera: camera, serial: 3)
        XCTAssertTrue(reference.image(for: 3) === third)
    }

    func testImageTheNetworkAlreadySawBecomesTheNextEmptyBoardAtOnce() throws {
        let reference = BoardReference()
        let image = try XCTUnwrap(VisionNetwork.probe(side: BoardImage.size))
        // Po zapsané šipce je prázdným terčem obraz, ve kterém ji síť našla: nic se nenarovnává znovu.
        reference.store(image, serial: 7)
        XCTAssertTrue(reference.isRequested(7))
        XCTAssertTrue(reference.image(for: 7) === image)
        // Na obraz, který se nechystá, se nečeká déle, než kolik se řeklo.
        let asked = Date()
        XCTAssertNil(reference.image(for: 8, wait: 0.05))
        XCTAssertLessThan(Date().timeIntervalSince(asked), 0.5)
    }

    func testNetworkWaitsForTheEmptyBoardThatIsStillBeingRendered() throws {
        let reference = BoardReference()
        let image = try XCTUnwrap(VisionNetwork.probe(side: BoardImage.size))
        let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: 720, height: 1280, placing: image, at: (x: 40, y: 300)))
        let camera = [0.3, 0, 0.5, 0, 0.17, 0.5, 0, 0, 1]
        reference.request(5)
        // Šipka se poznala dřív, než se obraz „před“ stihl narovnat.
        XCTAssertNil(reference.image(for: 5))
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) {
            reference.render(frame, camera: camera, serial: 5)
        }
        XCTAssertNotNil(reference.image(for: 5, wait: 2))
    }

    func testReferenceKeepsTheEmptyBoardFromTheStartOfTheVisit() throws {
        let reference = BoardReference()
        let image = try XCTUnwrap(VisionNetwork.probe(side: BoardImage.size))
        let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: 720, height: 1280, placing: image, at: (x: 40, y: 300)))
        let camera = [0.3, 0, 0.5, 0, 0.17, 0.5, 0, 0, 1]
        // Prázdný terč kola a po něm terč po každé ze tří šipek.
        for serial in 1...4 {
            reference.request(serial)
            reference.render(frame, camera: camera, serial: serial)
        }
        // Po vytahování šipek se hlídání vrací k prvnímu: jeho obraz pro síť pořád je.
        XCTAssertTrue(reference.isRequested(1))
        XCTAssertNotNil(reference.image(for: 1))
        XCTAssertNotNil(reference.image(for: 4))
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

    func testProbeImagesForTwoInputsDiffer() throws {
        func bytes(_ variant: Int) throws -> [UInt8] {
            let image = try XCTUnwrap(VisionNetwork.probe(side: 32, variant: variant))
            CVPixelBufferLockBaseAddress(image, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(image, .readOnly) }
            let base = try XCTUnwrap(CVPixelBufferGetBaseAddress(image)).assumingMemoryBound(to: UInt8.self)
            return Array(UnsafeBufferPointer(start: base, count: CVPixelBufferGetBytesPerRow(image) * 32))
        }
        XCTAssertNotEqual(try bytes(0), try bytes(1))
    }

    func testMissingModelIsNotAvailable() throws {
        let missing = DartTipModel(named: "NoSuchModel")
        XCTAssertFalse(missing.isAvailable)
        missing.prepare()
        let image = try XCTUnwrap(FrameWarp.empty(size: BoardImage.size))
        XCTAssertNil(missing.tips(inBoardImage: image, reference: image))
    }

    private func pairSamples() throws -> [ModelFixtures.Sample] {
        try XCTSkipUnless(DartTipModel.shared.isAvailable, "Síť na hroty v aplikaci není.")
        let samples = try XCTUnwrap(ModelFixtures.samples("pair"), "V testech chybí ukázkové snímky.")
        XCTAssertFalse(samples.isEmpty)
        return samples
    }

    /// Síť přibalená v aplikaci musí na ukázkových dvojicích najít stejný hrot nové šipky jako při tréninku.
    /// Ukázky (narovnané snímky z DeepDarts před šipkou a po ní) a očekávané body vyrábí `Tools/DartVision/export.py`.
    func testBundledModelFindsTheNewTipAsInTraining() throws {
        var compared = 0
        for sample in try pairSamples() {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size), sample.image)
            let before = try XCTUnwrap(sample.reference.flatMap { ModelFixtures.image($0, side: BoardImage.size) }, sample.image)
            let found = try XCTUnwrap(DartTipModel.shared.tips(inBoardImage: image, reference: before), sample.image)
            // Body těsně u prahu můžou po zaokrouhlení vyjít pod ním, ty se neporovnávají.
            let expected = sample.points.filter { $0.confidence >= Double(DartTipModel.threshold) + 0.05 }
            for point in expected {
                let board = BoardImage.board(SIMD2(point.x, point.y))
                let nearest = try XCTUnwrap(found.min { simd_distance($0.board, board) < simd_distance($1.board, board) }, sample.image)
                // Do 2 pixelů (1,4 mm): rozdíl mezi výpočtem v šestnácti a dvaatřiceti bitech.
                XCTAssertLessThan(simd_distance(nearest.board, board), 2 / (Double(BoardImage.size) / (2 * BoardImage.reach)), "\(sample.image) \(point)")
                XCTAssertEqual(nearest.confidence, point.confidence, accuracy: 0.1, sample.image)
                compared += 1
            }
            let sure = found.filter { $0.confidence >= Double(DartTipModel.threshold) }
            XCTAssertLessThanOrEqual(sure.count, sample.points.count + 1, sample.image)
        }
        XCTAssertGreaterThan(compared, 0, "Ukázky nemají žádný jistý hrot, test by nic nehlídal.")
    }

    /// Šipky, které v terči byly už předtím, nová nejsou: dvakrát stejný snímek nedá žádný jistý hrot.
    func testNothingNewMeansNoTip() throws {
        for sample in try pairSamples() {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size), sample.image)
            let found = try XCTUnwrap(DartTipModel.shared.tips(inBoardImage: image, reference: image), sample.image)
            XCTAssertTrue(found.allSatisfy { $0.confidence < Double(DartTipModel.threshold) }, "\(sample.image) \(found)")
        }
    }

    /// Celá cesta jako v zápase: snímky kamery v YCbCr před šipkou a po ní, narovnání terče podle mapy,
    /// síť, výběr hrotu a pole, do kterého padl.
    func testNewTipComesOutOfCameraFramesWhereItIsOnTheBoard() throws {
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
        for (index, sample) in try pairSamples().enumerated() {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardImage.size), sample.image)
            let before = try XCTUnwrap(sample.reference.flatMap { ModelFixtures.image($0, side: BoardImage.size) }, sample.image)
            let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: image, at: origin))
            let earlier = try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: before, at: origin))
            let reference = BoardReference()
            reference.render(earlier, camera: camera, serial: index)
            let empty = try XCTUnwrap(reference.image(for: index), sample.image)
            let found = try XCTUnwrap(DartTipModel.shared.tips(in: frame, camera: camera, reference: empty), sample.image)
            // Barva má ve snímku kamery poloviční rozlišení, jistota se tím trochu hne: porovnávají se jen jasné hroty.
            guard let point = sample.points.first, point.confidence >= Double(DartTipModel.threshold) + 0.2 else { continue }
            let board = BoardImage.board(SIMD2(point.x, point.y))
            // Skvrna z rozdílu obrazu leží jinde než hrot (letka): výběr se přesto řídí hrotem ze sítě.
            let flight = board + SIMD2(0.2, -0.3)
            let pick = DartFusion.pick(shape: flight, blob: [flight], candidates: found)
            XCTAssertEqual(pick.source, .model, sample.image)
            XCTAssertLessThan(simd_distance(pick.board, board), 2 / scale, "\(sample.image) \(point)")
            compared += 1
        }
        XCTAssertGreaterThan(compared, 0, "Ukázky nemají žádný jasný hrot, test by nic nehlídal.")
    }
}

import XCTest
import simd
@testable import Dartiqo

/// Záchrana kalibrace sítí: čtyři body terče, mapa z nich a výřezy snímku, ve kterých se terč hledá.
final class BoardPointTests: XCTestCase {
    /// Mapa deska → obraz (0…1) pro terč se středem `center`, poloměrem `radius` (zlomek šířky), nakloněný a pootočený.
    private func camera(center: SIMD2<Double> = SIMD2(0.5, 0.45), radius: Double = 0.3, aspect: Double = 0.5625, turn: Double = 0, tilt: SIMD2<Double> = .zero) -> [Double] {
        let c = cos(turn) * radius, s = sin(turn) * radius
        return [c, -s, center.x, s * aspect, c * aspect, center.y, tilt.x, tilt.y, 1]
    }

    func testFourPointsGiveBackTheMapEvenWhenTheBoardIsTiltedAndTurned() throws {
        let truth = camera(turn: 0.2, tilt: SIMD2(0.12, -0.08))
        let points = BoardPointModel.board.compactMap { PlaneFit.project(truth, $0) }
        let matrix = try XCTUnwrap(BoardPointModel.map(from: points))
        for board in [SIMD2(0.0, 0.0), SIMD2(0.0, -0.6), SIMD2(0.7, 0.3), SIMD2(-0.97, 0.1)] {
            let expected = try XCTUnwrap(PlaneFit.project(truth, board))
            let found = try XCTUnwrap(PlaneFit.project(matrix, board))
            XCTAssertEqual(found.x, expected.x, accuracy: 1e-6)
            XCTAssertEqual(found.y, expected.y, accuracy: 1e-6)
        }
        // Síť ví, který bod je který: 20 je tam, kde ji má terč, ne nahoře v obraze.
        let twenty = try XCTUnwrap(PlaneFit.project(matrix, SIMD2(0, -0.8)))
        let mapper = BoardMapper(calibration: try XCTUnwrap(BoardCalibration(homography: matrix, previewAspect: 0.5625)))
        XCTAssertEqual(mapper.dart(at: NormPoint(x: twenty.x, y: twenty.y)), Dart(20, 1))
    }

    func testPointsThatAreNotABoardSeenFromTheFrontGiveNoMap() {
        let truth = camera()
        let points = BoardPointModel.board.compactMap { PlaneFit.project(truth, $0) }
        // Dva body prohozené: obrys se kříží.
        XCTAssertNil(BoardPointModel.map(from: [points[1], points[0], points[2], points[3]]))
        // Zrcadlově: terč by byl vidět zezadu.
        XCTAssertNil(BoardPointModel.map(from: [points[0], points[1], points[3], points[2]]))
        // Skoro v jednom bodě.
        XCTAssertNil(BoardPointModel.map(from: points.map { SIMD2(0.5, 0.5) + ($0 - SIMD2(0.5, 0.5)) * 0.01 }))
        XCTAssertNil(BoardPointModel.map(from: Array(points.prefix(3))))
        XCTAssertNil(BoardPointModel.map(from: [points[0], points[1], points[2], SIMD2(.nan, 0.5)]))
    }

    func testDecodeTakesTheStrongestPointOfEachChannel() throws {
        let cells = BoardPointModel.size / BoardPointModel.stride
        let area = cells * cells
        var heat = [Float](repeating: 0, count: 4 * area)
        var offset = [Float](repeating: 0, count: 2 * area)
        let spots = [(row: 10, column: 40), (row: 80, column: 50), (row: 44, column: 8), (row: 46, column: 88)]
        for (channel, spot) in spots.enumerated() {
            heat[channel * area + spot.row * cells + spot.column] = 0.9 - Float(channel) * 0.1
            heat[channel * area + 3 * cells + 3] = 0.2
        }
        offset[spots[0].row * cells + spots[0].column] = 0.5
        offset[area + spots[0].row * cells + spots[0].column] = 0.75
        let found = try XCTUnwrap(BoardPointModel.decode(heat: heat, offset: offset, cells: cells))
        XCTAssertEqual(found.points.count, 4)
        XCTAssertEqual(found.points[0].x, 40.5 * 4, accuracy: 1e-9)
        XCTAssertEqual(found.points[0].y, 10.75 * 4, accuracy: 1e-9)
        XCTAssertEqual(found.points[3].x, 88 * 4, accuracy: 1e-9)
        XCTAssertEqual(found.confidence, 0.6, accuracy: 1e-6)
        // Jeden bod chybí: terč se nebere.
        heat[2 * area + spots[2].row * cells + spots[2].column] = 0.1
        XCTAssertNil(BoardPointModel.decode(heat: heat, offset: offset, cells: cells))
    }

    func testPointAtTheEdgeOfTheCropMeansTheBoardIsCutOff() {
        let cells = BoardPointModel.size / BoardPointModel.stride
        let area = cells * cells
        let offset = [Float](repeating: 0.5, count: 2 * area)
        func heat(left column: Int) -> [Float] {
            var heat = [Float](repeating: 0, count: 4 * area)
            heat[0 * area + 10 * cells + 48] = 0.9
            heat[1 * area + 80 * cells + 48] = 0.9
            heat[2 * area + 45 * cells + column] = 0.9
            heat[3 * area + 45 * cells + 85] = 0.9
            return heat
        }
        XCTAssertNotNil(BoardPointModel.decode(heat: heat(left: 10), offset: offset, cells: cells))
        // Levý bod jen 6 pixelů od okraje výřezu.
        XCTAssertNil(BoardPointModel.decode(heat: heat(left: 1), offset: offset, cells: cells))
        XCTAssertNotNil(BoardPointModel.decode(heat: heat(left: 2), offset: offset, cells: cells))
    }

    func testCropPutsTheBoardInTheMiddleAtTheSizeTheModelLearnedOn() {
        let aspect = 0.5625
        let crop = BoardPointModel.crop(center: SIMD2(0.4, 0.55), radius: 0.27, aspect: aspect)
        XCTAssertEqual(Double(crop.midX), 0.4, accuracy: 1e-9)
        XCTAssertEqual(Double(crop.midY), 0.55, accuracy: 1e-9)
        // Poloměr doublu zabere `fill` šířky výřezu a výřez je v pixelech čtverec.
        XCTAssertEqual(0.27 / Double(crop.width), BoardPointModel.fill, accuracy: 1e-9)
        XCTAssertEqual(Double(crop.height) / Double(crop.width), aspect, accuracy: 1e-9)

        let portrait = BoardPointModel.centerCrop(aspect: aspect)
        XCTAssertEqual(Double(portrait.width), 1, accuracy: 1e-9)
        XCTAssertEqual(Double(portrait.height), aspect, accuracy: 1e-9)
        XCTAssertEqual(Double(portrait.midY), 0.5, accuracy: 1e-9)
        let landscape = BoardPointModel.centerCrop(aspect: 1 / aspect)
        XCTAssertEqual(Double(landscape.height), 1, accuracy: 1e-9)
        XCTAssertEqual(Double(landscape.width), aspect, accuracy: 1e-9)
    }

    func testAnalyzerLooksAroundTheKnownMapFirstThenTheColourRimThenTheMiddle() {
        let aspect = 0.5625
        let map = camera(center: SIMD2(0.6, 0.4), radius: 0.25, aspect: aspect)
        let scan = BoardDetector.Scan(width: 180, height: 320, center: SIMD2(72, 160), radius: 45 * BoardDetector.doubleMid, rays: [])
        let crops = BoardFrameAnalyzer.crops(reference: map, scan: scan, aspect: aspect)
        XCTAssertEqual(crops.count, 3)
        XCTAssertEqual(Double(crops[0].midX), 0.6, accuracy: 1e-6)
        XCTAssertEqual(Double(crops[0].midY), 0.4, accuracy: 1e-6)
        XCTAssertEqual(Double(crops[0].width), 0.25 / BoardPointModel.fill, accuracy: 1e-6)
        XCTAssertEqual(Double(crops[1].midX), 0.4, accuracy: 1e-6)
        XCTAssertEqual(Double(crops[1].midY), 0.5, accuracy: 1e-6)
        XCTAssertEqual(Double(crops[1].width), 0.25 / BoardPointModel.fill, accuracy: 1e-6)
        XCTAssertEqual(crops[2], BoardPointModel.centerCrop(aspect: aspect))
        XCTAssertEqual(BoardFrameAnalyzer.crops(reference: nil, scan: nil, aspect: aspect), [BoardPointModel.centerCrop(aspect: aspect)])
    }

    func testDetectionFromTheModelAloneIsUsableButNotRatedAsExact() throws {
        let truth = camera()
        let points = BoardPointModel.board.compactMap { PlaneFit.project(truth, $0) }
        let matrix = try XCTUnwrap(BoardPointModel.map(from: points))
        let detection = try XCTUnwrap(BoardPointModel.detection(BoardPointModel.Found(matrix: matrix, points: points, confidence: 0.9)))
        XCTAssertEqual(detection.rim.count, 48)
        XCTAssertFalse(detection.tracked)
        XCTAssertEqual(detection.center.x, 0.5, accuracy: 1e-6)
        let frame = VisionFrame(bufferWidth: 0.5625, bufferHeight: 1, previewWidth: 0.5625, previewHeight: 1)
        let solution = try XCTUnwrap(BoardVision.solve(detection, frame: frame))
        XCTAssertNotNil(solution.calibration?.homography)
        XCTAssertGreaterThan(solution.fit, 0.4)
        XCTAssertLessThan(solution.fit, 0.7)
    }

    func testBundledModelFindsTheSamePointsAsInTraining() throws {
        let model = BoardPointModel.shared
        try XCTSkipUnless(model.isAvailable, "Síť na body terče v aplikaci není.")
        let samples = try XCTUnwrap(ModelFixtures.samples("board"), "V testech chybí ukázkové snímky.")
        XCTAssertFalse(samples.isEmpty)
        var compared = 0
        for sample in samples {
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardPointModel.size), sample.image)
            let found = model.points(inImage: image)
            // Terč, kde při exportu vyšly všechny čtyři body s rezervou nad prahem, musí vyjít i tady.
            let sure = sample.points.filter { $0.confidence >= Double(BoardPointModel.threshold) + 0.05 }
            guard Set(sure.map(\.channel)) == [0, 1, 2, 3] else { continue }
            let points = try XCTUnwrap(found, sample.image).points
            for channel in 0..<4 {
                let expected = try XCTUnwrap(sure.filter { $0.channel == channel }.max { $0.confidence < $1.confidence })
                XCTAssertLessThan(simd_distance(points[channel], SIMD2(expected.x, expected.y)), 2, "\(sample.image) bod \(channel)")
                compared += 1
            }
        }
        XCTAssertGreaterThan(compared, 0, "V ukázkách není žádný celý terč, test by nic nehlídal.")
    }

    /// Celá cesta jako při kalibraci: snímek kamery v YCbCr, výřez, síť, mapa deska → obraz kamery.
    func testBoardIsFoundInACameraFrameAndGivesItsMap() throws {
        let model = BoardPointModel.shared
        try XCTSkipUnless(model.isAvailable, "Síť na body terče v aplikaci není.")
        let samples = try XCTUnwrap(ModelFixtures.samples("board"), "V testech chybí ukázkové snímky.")
        let width = 720.0, height = 1280.0, origin = (x: 100, y: 400)
        let side = Double(BoardPointModel.size)
        // Výřez přesně přes vložený obraz: střed jeho prvního pixelu je o půl pixelu za rohem.
        let crop = CGRect(x: (Double(origin.x) + 0.5) / width, y: (Double(origin.y) + 0.5) / height, width: side / width, height: side / height)
        var compared = 0
        for sample in samples {
            let sure = sample.points.filter { $0.confidence >= Double(BoardPointModel.threshold) + 0.2 }
            guard Set(sure.map(\.channel)) == [0, 1, 2, 3] else { continue }
            let image = try XCTUnwrap(ModelFixtures.image(sample.image, side: BoardPointModel.size), sample.image)
            let frame = try XCTUnwrap(ModelFixtures.cameraFrame(width: Int(width), height: Int(height), placing: image, at: origin))
            let found = try XCTUnwrap(model.find(in: frame, crop: crop), sample.image)
            for channel in 0..<4 {
                let expected = try XCTUnwrap(sure.filter { $0.channel == channel }.max { $0.confidence < $1.confidence })
                let seen = SIMD2((expected.x + Double(origin.x) + 0.5) / width, (expected.y + Double(origin.y) + 0.5) / height)
                // Do 2 pixelů snímku.
                XCTAssertLessThan(abs(found.points[channel].x - seen.x) * width, 2, "\(sample.image) bod \(channel)")
                XCTAssertLessThan(abs(found.points[channel].y - seen.y) * height, 2, "\(sample.image) bod \(channel)")
                // Mapa vede bod desky tam, kde ho síť viděla.
                let mapped = try XCTUnwrap(PlaneFit.project(found.matrix, BoardPointModel.board[channel]))
                XCTAssertLessThan(simd_distance(mapped, found.points[channel]), 1e-6)
                compared += 1
            }
        }
        XCTAssertGreaterThan(compared, 0, "V ukázkách není žádný celý terč, test by nic nehlídal.")
    }
}

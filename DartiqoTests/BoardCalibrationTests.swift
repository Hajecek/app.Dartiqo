import XCTest
import simd
@testable import Dartiqo

final class BoardCalibrationTests: XCTestCase {
    private func circularCalibration(centerX: Double = 0.5, centerY: Double = 0.42, radius: Double = 0.28, rotation: Double = 0, aspect: Double = 0.46) -> BoardCalibration {
        BoardCalibration(
            center: NormPoint(x: centerX, y: centerY),
            radius: radius,
            rotationDegrees: rotation,
            previewAspect: aspect,
            calibratedAt: Date()
        )
    }

    func testPerfectCircleMapsEverySegmentAndRing() {
        let mapper = BoardMapper(calibration: circularCalibration())
        XCTAssertTrue(mapper.isReady)
        XCTAssertTrue(mapper.quality.isReady)

        for (index, segment) in BoardGeometry.sectors.enumerated() {
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            for (radius, multiplier) in [(0.8, 1), (0.606, 3), (0.976, 2)] as [(Double, Int)] {
                let boardX = cos(angle) * radius
                let boardY = sin(angle) * radius
                let image = try! XCTUnwrap(mapper.imagePoint(boardX: boardX, boardY: boardY))
                XCTAssertEqual(mapper.dart(at: image), Dart(segment, multiplier), "\(segment)x\(multiplier)")
            }
        }
        XCTAssertEqual(mapper.dart(at: try! XCTUnwrap(mapper.imagePoint(boardX: 0, boardY: 0))), Dart(25, 2))
        let outerBull = try! XCTUnwrap(mapper.imagePoint(boardX: 0, boardY: -0.07))
        XCTAssertEqual(mapper.dart(at: outerBull), Dart(25, 1))
        let miss = try! XCTUnwrap(mapper.imagePoint(boardX: 0, boardY: -1.15))
        XCTAssertEqual(mapper.dart(at: miss), .miss)
    }

    func testRotationMovesSegmentClassification() {
        let mapper = BoardMapper(calibration: circularCalibration(rotation: 9))
        let image = try! XCTUnwrap(mapper.imagePoint(boardX: 0, boardY: -0.8))
        let dart = mapper.dart(at: image)
        XCTAssertEqual(dart.segment, 20)
        XCTAssertEqual(dart.multiplier, 1)
    }

    func testLegacyAnchorsDecodeToCircle() throws {
        let json = """
        {"anchors":{"bull":{"x":0.5,"y":0.4},"outer20":{"x":0.5,"y":0.12},"outer6":{"x":0.78,"y":0.4},"outer3":{"x":0.5,"y":0.68},"outer11":{"x":0.22,"y":0.4}},"rotationDegrees":0,"previewAspect":0.46,"calibratedAt":0}
        """
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.center.x, 0.5, accuracy: 0.001)
        XCTAssertGreaterThan(decoded.radius, 0.1)
        XCTAssertTrue(BoardMapper(calibration: decoded).isReady)
    }

    func testSanitizedClampsCorruptValues() {
        var calibration = circularCalibration()
        calibration.rotationDegrees = 900
        calibration.radius = 9
        calibration.center = NormPoint(x: .nan, y: 2)
        let clean = calibration.sanitized()
        XCTAssertEqual(clean.rotationDegrees, 180)
        XCTAssertEqual(clean.radius, 0.7)
        XCTAssertTrue(clean.center.isUsable)
    }

    func testPersistenceRoundTrip() throws {
        var calibration = circularCalibration()
        calibration.rotationDegrees = -12.5
        let data = try JSONEncoder().encode(calibration)
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: data)
        XCTAssertEqual(decoded.center, calibration.center)
        XCTAssertEqual(decoded.radius, calibration.radius, accuracy: 1e-9)
        XCTAssertEqual(decoded.rotationDegrees, calibration.rotationDegrees, accuracy: 1e-9)
        XCTAssertTrue(BoardMapper(calibration: decoded).isReady)
    }

    func testLegacyStoredDataWithoutCalibrationStillDecodes() throws {
        let json = #"{"version":1,"profiles":[],"matches":[],"activeMatches":{},"haptics":true,"voice":false,"appearance":"dark","biometricLock":false}"#
        let stored = try JSONDecoder().decode(StoredData.self, from: Data(json.utf8))
        XCTAssertNil(stored.boardCalibration)
    }

    func testPreviewMappingRoundTripsTheCenter() {
        let frame = VisionFrame(bufferWidth: 1080, bufferHeight: 1920, previewWidth: 390, previewHeight: 844)
        let center = NormPoint(x: 0.5, y: 0.42)
        let preview = frame.previewPoint(center)
        let back = frame.bufferPoint(preview)
        XCTAssertEqual(back.x, center.x, accuracy: 0.001)
        XCTAssertEqual(back.y, center.y, accuracy: 0.001)
        XCTAssertEqual(preview.x, 0.5, accuracy: 0.02)
    }

    private struct Scene {
        var width = 300
        var height = 420
        var center = SIMD2<Double>(150, 200)
        var radius = 100.0
        var rotation = 0.0
        var tilt = SIMD2<Double>(0, 0)

        var matrix: [Double] {
            let c = cos(rotation * .pi / 180) * radius
            let s = sin(rotation * .pi / 180) * radius
            return [c, -s, center.x, s, c, center.y, tilt.x, tilt.y, 1]
        }

        var frame: VisionFrame {
            VisionFrame(bufferWidth: Double(width), bufferHeight: Double(height), previewWidth: Double(width), previewHeight: Double(height))
        }

        func image() -> ChromaImage {
            let inverse = PlaneFit.invert(matrix)!
            var cb = [UInt8](repeating: 128, count: width * height)
            var cr = [UInt8](repeating: 128, count: width * height)
            for y in 0..<height {
                for x in 0..<width {
                    guard let board = PlaneFit.project(inverse, SIMD2(Double(x) + 0.5, Double(y) + 0.5)) else { continue }
                    let r = simd_length(board)
                    let index = y * width + x
                    var red: Bool?
                    if r <= BoardGeometry.innerBull {
                        red = true
                    } else if r <= BoardGeometry.outerBull {
                        red = false
                    } else if (BoardGeometry.tripleInner...BoardGeometry.tripleOuter).contains(r) || (BoardGeometry.doubleInner...1).contains(r) {
                        var angle = atan2(board.y, board.x) + .pi / 2 + .pi / 20
                        angle = angle.truncatingRemainder(dividingBy: 2 * .pi)
                        if angle < 0 { angle += 2 * .pi }
                        red = Int(angle / (.pi / 10)) % 2 == 0
                    }
                    if let red {
                        cb[index] = red ? 100 : 90
                        cr[index] = red ? 205 : 70
                    } else {
                        cb[index] = UInt8(126 + (x * 7 + y * 3) % 5)
                        cr[index] = UInt8(126 + (x * 3 + y * 5) % 5)
                    }
                }
            }
            return ChromaImage(width: width, height: height, cb: cb, cr: cr)
        }

        func normalized(boardX: Double, boardY: Double) -> NormPoint {
            let point = PlaneFit.project(matrix, SIMD2(boardX, boardY))!
            return NormPoint(x: point.x / Double(width), y: point.y / Double(height))
        }

        func solve(numbers: [BoardDetector.Number] = []) -> BoardSolution? {
            BoardVision.solve(BoardDetector.detect(image(), numbers: numbers), frame: frame)
        }
    }

    private func assertMapsEverySegment(_ scene: Scene, rotatedBy offset: Int = 0, file: StaticString = #filePath, line: UInt = #line) throws {
        let solution = try XCTUnwrap(scene.solve(), file: file, line: line)
        let calibration = try XCTUnwrap(solution.calibration, file: file, line: line)
        let mapper = BoardMapper(calibration: calibration)
        XCTAssertTrue(mapper.isReady, file: file, line: line)
        for (index, segment) in BoardGeometry.sectors.enumerated() {
            let angle = -Double.pi / 2 + Double(index + offset) * Double.pi / 10
            for (radius, multiplier) in [(0.8, 1), (0.606, 3), (0.976, 2), (0.3, 1)] as [(Double, Int)] {
                let image = scene.normalized(boardX: cos(angle) * radius, boardY: sin(angle) * radius)
                XCTAssertEqual(mapper.dart(at: image), Dart(segment, multiplier), "\(segment)x\(multiplier)", file: file, line: line)
            }
        }
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: 0)), Dart(25, 2), file: file, line: line)
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0.065, boardY: 0)), Dart(25, 1), file: file, line: line)
    }

    func testColorsFindAnUprightBoard() throws {
        try assertMapsEverySegment(Scene())
    }

    func testColorsFindATiltedBoard() throws {
        try assertMapsEverySegment(Scene(rotation: 7, tilt: SIMD2(0.18, -0.12)))
    }

    func testNumbersPickTheTwentyOnASidewaysBoard() throws {
        var scene = Scene()
        scene.rotation = 90
        let numbers = [20, 1, 5].compactMap { value -> BoardDetector.Number? in
            guard let index = BoardGeometry.sectors.firstIndex(of: value) else { return nil }
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            let point = scene.normalized(boardX: cos(angle) * 1.12, boardY: sin(angle) * 1.12)
            return BoardDetector.Number(value: value, point: SIMD2(point.x, point.y))
        }
        let solution = try XCTUnwrap(scene.solve(numbers: numbers))
        let mapper = BoardMapper(calibration: try XCTUnwrap(solution.calibration))
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: -0.8)).segment, 20)
    }

    func testEmptyFrameFindsNothing() {
        let blank = ChromaImage(width: 200, height: 200, cb: Array(repeating: 128, count: 40_000), cr: Array(repeating: 128, count: 40_000))
        XCTAssertNil(BoardDetector.detect(blank))
    }

    func testTrackLocksSavesAndTurnsTheNumbers() throws {
        let scene = Scene()
        let solution = try XCTUnwrap(scene.solve())
        var track = BoardTrack()
        track.ingest(solution)
        XCTAssertNotEqual(track.readiness, .aligned)
        for _ in 0..<8 { track.ingest(solution) }
        XCTAssertEqual(track.readiness, .aligned)
        XCTAssertTrue(track.wantsSave)
        let top = scene.normalized(boardX: 0, boardY: -0.8)
        XCTAssertEqual(BoardMapper(calibration: track.calibration).dart(at: top).segment, 20)
        track.rotate(by: 1)
        XCTAssertEqual(BoardMapper(calibration: track.calibration).dart(at: top).segment, 5)
        track.rotate(by: -1)
        XCTAssertEqual(BoardMapper(calibration: track.calibration).dart(at: top).segment, 20)
    }

    func testHomographyCalibrationRoundTrips() throws {
        let calibration = try XCTUnwrap(Scene(rotation: 4, tilt: SIMD2(0.1, 0.05)).solve()?.calibration)
        let data = try JSONEncoder().encode(calibration)
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: data)
        XCTAssertEqual(decoded.homography?.count, 9)
        let point = NormPoint(x: 0.52, y: 0.31)
        XCTAssertEqual(BoardMapper(calibration: decoded).dart(at: point), BoardMapper(calibration: calibration).dart(at: point))
    }


    func testCameraMapFitsAnyPreviewSize() throws {
        let scene = Scene(rotation: 3, tilt: SIMD2(0.08, -0.05))
        var calibration = try XCTUnwrap(scene.solve()?.calibration)
        calibration.camera = PlaneFit.multiply(PlaneFit.invert(BoardVision.previewTransform(scene.frame))!, calibration.homography!)
        calibration.cameraAspect = scene.frame.bufferAspect
        calibration.calibratedAt = Date()
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: JSONEncoder().encode(calibration))
        XCTAssertTrue(decoded.isCameraMapped)

        for (width, height) in [(390.0, 844.0), (360.0, 460.0), (300.0, 420.0)] {
            let frame = VisionFrame(bufferWidth: Double(scene.width), bufferHeight: Double(scene.height), previewWidth: width, previewHeight: height)
            let mapper = BoardMapper(calibration: decoded.fitted(previewWidth: width, previewHeight: height))
            for (boardX, boardY, expected) in [(0.0, -0.8, Dart(20)), (0.606, 0.0, Dart(6, 3)), (0.0, 0.976, Dart(3, 2)), (0.0, 0.0, Dart(25, 2))] {
                let preview = frame.previewPoint(scene.normalized(boardX: boardX, boardY: boardY))
                XCTAssertEqual(mapper.dart(at: preview), expected, "\(width)x\(height)")
            }
        }
    }

    func testCorrectionsTeachTheMapAConsistentOffset() throws {
        var calibration = try XCTUnwrap(Scene().solve()?.calibration)
        calibration.camera = calibration.homography
        calibration.cameraAspect = 1
        calibration.calibratedAt = Date()
        let mapper = BoardMapper(calibration: calibration)
        let shift = SIMD2(0.0, 0.05)
        var samples: [DartSample] = []
        for (index, segment) in BoardGeometry.sectors.enumerated() where index % 2 == 0 {
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            let truth = SIMD2(cos(angle), sin(angle)) * 0.976
            let seen = PlaneFit.project(calibration.camera!, truth + shift)!
            samples.append(DartSample(x: seen.x, y: seen.y, segment: segment, multiplier: 2, corrected: true))
        }
        let first = samples[0]
        let before = mapper.dart(at: NormPoint(x: first.x, y: first.y))
        XCTAssertNotEqual(before, Dart(20, 2))

        let learned = DartLearning.learn(calibration, adding: samples)
        XCTAssertNotNil(learned.learned)
        let taught = BoardMapper(calibration: learned)
        var right = 0
        for sample in samples where taught.dart(at: NormPoint(x: sample.x, y: sample.y)) == Dart(sample.segment, sample.multiplier) {
            right += 1
        }
        XCTAssertGreaterThanOrEqual(right, samples.count - 1)
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: JSONEncoder().encode(learned))
        XCTAssertEqual(decoded.samples?.count, samples.count)
        XCTAssertEqual(decoded.learned?.count, 6)
    }

    func testCorrectionFarFromTheSeenPointDoesNotMoveTheMap() throws {
        var calibration = try XCTUnwrap(Scene().solve()?.calibration)
        calibration.camera = calibration.homography
        calibration.cameraAspect = 1
        // Kamera vzala za hrot letku v jednoduché dvacítce, hráč hod opravil na trojitou čtyřku. Hrot byl
        // o osm centimetrů jinde: to je chyba hledání hrotu, ne mapy, a mapa se podle ní posunout nesmí.
        let seen = try XCTUnwrap(PlaneFit.project(calibration.camera!, SIMD2(0.1, -0.8)))
        let learned = DartLearning.learn(calibration, adding: [DartSample(x: seen.x, y: seen.y, segment: 4, multiplier: 3, corrected: true)])
        XCTAssertNil(learned.learned)
        XCTAssertEqual(learned.samples?.count, 1)
        // Oprava o kousek (hrot u drátu, pole vedle) mapu posune.
        let close = try XCTUnwrap(PlaneFit.project(calibration.camera!, SIMD2(0.17, -0.8)))
        let nudged = DartLearning.learn(calibration, adding: [DartSample(x: close.x, y: close.y, segment: 20, multiplier: 1, corrected: true)])
        XCTAssertNotNil(nudged.learned)
    }

    func testTipMarkedOnThePhotoCountsAsACorrectionButDoesNotMoveTheMap() throws {
        var calibration = try XCTUnwrap(Scene().solve()?.calibration)
        calibration.camera = calibration.homography
        calibration.cameraAspect = 1
        // Hráč na fotce ukázal, kde hrot je, a pole k němu dala mapa sama. O mapě to nic nového neříká,
        // ani když bod leží těsně u drátu (obyčejná oprava by ji tam posunula, viz test výše).
        let close = try XCTUnwrap(PlaneFit.project(calibration.camera!, SIMD2(0.17, -0.8)))
        let sample = DartSample(x: close.x, y: close.y, segment: 20, multiplier: 1, corrected: true, marked: true)
        let learned = DartLearning.learn(calibration, adding: [sample])
        XCTAssertNil(learned.learned)
        // Do úspěšnosti kamery se počítá jako oprava.
        XCTAssertEqual(learned.samples?.filter(\.corrected).count, 1)
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: JSONEncoder().encode(learned))
        XCTAssertEqual(decoded.samples, [sample])
        // Vzorky uložené dřív tu značku nemají a čtou se dál.
        let old = try JSONDecoder().decode(DartSample.self, from: Data(#"{"x":0.5,"y":0.3,"segment":20,"multiplier":1,"corrected":true}"#.utf8))
        XCTAssertNil(old.marked)
    }

    func testSamplesMeasuredByTheOldTipEstimateAreDroppedOnLoad() throws {
        var calibration = try XCTUnwrap(Scene().solve()?.calibration)
        calibration.camera = calibration.homography
        calibration.cameraAspect = 1
        calibration.learned = [1, 0, 0.04, 0, 1, -0.03]
        calibration.samples = [DartSample(x: 0.5, y: 0.3, segment: 20, multiplier: 1, corrected: true)]
        let data = try JSONEncoder().encode(calibration)
        var saved = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(saved["learningVersion"] as? Int, DartLearning.version)
        let kept = try JSONDecoder().decode(BoardCalibration.self, from: data)
        XCTAssertEqual(kept.learned, calibration.learned)
        XCTAssertEqual(kept.samples, calibration.samples)
        // Kalibrace uložená starší verzí: vzorky měřil odhad z tvaru skvrny (často letka), korekce z nich je pryč.
        saved.removeValue(forKey: "learningVersion")
        let old = try JSONDecoder().decode(BoardCalibration.self, from: JSONSerialization.data(withJSONObject: saved))
        XCTAssertNil(old.learned)
        XCTAssertNil(old.samples)
        XCTAssertEqual(old.camera, calibration.camera)
    }

    func testConfirmedHitsAloneDoNotMoveTheMap() throws {
        var calibration = try XCTUnwrap(Scene().solve()?.calibration)
        calibration.camera = calibration.homography
        calibration.cameraAspect = 1
        let learned = DartLearning.learn(calibration, adding: [DartSample(x: 0.5, y: 0.3, segment: 20, multiplier: 1, corrected: false)])
        XCTAssertNil(learned.learned)
        XCTAssertEqual(learned.samples?.count, 1)
    }

    func testTipIsTheEndTowardsTheVanishingPoint() {
        let empty = Array(repeating: UInt8(0), count: 32 * 32)
        var current = empty
        for y in 4...12 { current[y * 32 + 16] = 80 }
        let up = DartBlobs.tips(current: current, reference: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.9), vanish: NormPoint(x: 0.5, y: 0))
        XCTAssertEqual(try XCTUnwrap(up.first).y, 4.5 / 32, accuracy: 0.04)
        let down = DartBlobs.tips(current: current, reference: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.1), vanish: NormPoint(x: 0.5, y: 1))
        XCTAssertEqual(try XCTUnwrap(down.first).y, 12.5 / 32, accuracy: 0.04)
    }

    func testFrontalCameraLooksStraightIntoTheBoard() throws {
        let camera = [0.3, 0, 0.5, 0, 0.17, 0.45, 0, 0, 1]
        let vanish = try XCTUnwrap(DartAxis.vanishingPoint(camera: camera, aspect: 0.5625))
        XCTAssertEqual(vanish.x, 0.5, accuracy: 0.01)
        XCTAssertEqual(vanish.y, 0.5, accuracy: 0.01)
    }

    func testBrightnessChangeIsNotADart() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(80), count: 32 * 32)
        let brighter = Array(repeating: UInt8(130), count: 32 * 32)
        for _ in 0..<4 { _ = watch.ingest(luma: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }) }
        for _ in 0..<8 {
            XCTAssertNil(watch.ingest(luma: brighter, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }))
        }
    }

    func testHandInFrameStopsTheWatchUntilTheBoardIsFree() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        var hand = empty
        for y in 4..<28 { for x in 4..<28 { hand[y * 32 + x] = 200 } }
        var leftover = empty
        for y in 4...12 { leftover[y * 32 + 16] = 200 }
        let ingest = { (watch: inout DartWatch, luma: [UInt8]) in
            watch.ingest(luma: luma, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true })
        }
        for _ in 0..<4 { _ = ingest(&watch, empty) }
        for _ in 0..<3 { XCTAssertNil(ingest(&watch, hand)) }
        XCTAssertTrue(watch.disturbed)
        // Ruka je pryč. Co v terči zůstalo, se nezapíše hned: musí to chvíli držet.
        for _ in 0..<8 { XCTAssertNil(ingest(&watch, leftover)) }
        XCTAssertFalse(watch.disturbed)
    }

    func testMovedBoardBecomesTheNewEmptyBoardAndDartsCountAgain() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        // Terč posunutý: velká trvalá změna, která už nezmizí.
        var moved = empty
        for y in 2..<30 { for x in 2..<30 where (x + y) % 3 == 0 { moved[y * 32 + x] = 200 } }
        let ingest = { (watch: inout DartWatch, luma: [UInt8]) in
            watch.ingest(luma: luma, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true })
        }
        for _ in 0..<4 { _ = ingest(&watch, empty) }
        _ = ingest(&watch, moved)
        XCTAssertTrue(watch.disturbed)
        for _ in 0..<(DartWatch.settleFrames + 2) { _ = ingest(&watch, moved) }
        XCTAssertFalse(watch.disturbed)
        var dart = moved
        for y in 10...16 { dart[y * 32 + 9] = 120 }
        var hit: NormPoint?
        for _ in 0..<(DartWatch.steadyFrames + 2) where hit == nil { hit = ingest(&watch, dart) }
        XCTAssertNotNil(hit)
    }

    func testTrackingFindsTheBoardAgainAfterABigMove() throws {
        let calibrated = Scene()
        var moved = calibrated
        moved.center += SIMD2(45, 40)
        moved.radius = 125
        moved.rotation = 3
        let prior = unitMap(calibrated)
        XCTAssertNil(BoardRefiner.track(moved.image(), prior: prior))
        let guess = try XCTUnwrap(BoardRefiner.recentred(prior, in: moved.image()))
        try assertTracked(BoardRefiner.track(moved.image(), prior: guess), moved)
    }

    /// Kamera vidí terč s šipkami: jas v pixelech, šipka kolmo z desky (hrot, tmavé tělo, letka).
    private struct CameraFeed {
        var width = 300
        var height = 520
        var seed: UInt64 = 3

        mutating func noise() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 11) / Double(1 << 53) - 0.5
        }

        static func paint(_ p: SIMD2<Double>) -> Double {
            let r = simd_length(p)
            if r > 1.32 { return 150 }
            if r > 1 { return 25 }
            if r <= BoardGeometry.outerBull { return r <= BoardGeometry.innerBull ? 70 : 95 }
            var a = atan2(p.y, p.x) + .pi / 2 + .pi / 20
            a = a.truncatingRemainder(dividingBy: 2 * .pi)
            if a < 0 { a += 2 * .pi }
            let even = Int(a / (.pi / 10)) % 2 == 0
            if (BoardGeometry.tripleInner...BoardGeometry.tripleOuter).contains(r) || r >= BoardGeometry.doubleInner { return even ? 70 : 95 }
            return even ? 30 : 215
        }

        mutating func frame(_ matrix: [Double], darts: [SIMD2<Double>], shake: SIMD2<Double>) -> [UInt8] {
            let inverse = PlaneFit.invert(matrix)!
            let unit = PlaneFit.multiply([1 / Double(width), 0, 0, 0, 1 / Double(height), 0, 0, 0, 1], matrix)
            let vanish = DartAxis.vanishingPoint(camera: unit, aspect: Double(width) / Double(height))!
            let v = SIMD2(vanish.x * Double(width), vanish.y * Double(height))
            let lines = darts.map { tip -> (SIMD2<Double>, SIMD2<Double>) in
                let start = PlaneFit.project(matrix, tip)!
                return (start, start + simd_normalize(start - v) * 40)
            }
            var out = [UInt8](repeating: 0, count: width * height)
            for y in 0..<height {
                for x in 0..<width {
                    let q = SIMD2(Double(x) + 0.5, Double(y) + 0.5) - shake
                    var value = 0.0
                    for oy in [-0.25, 0.25] {
                        for ox in [-0.25, 0.25] { value += Self.paint(PlaneFit.project(inverse, q + SIMD2(ox, oy))!) / 4 }
                    }
                    for (a, b) in lines {
                        let ab = b - a
                        let t = simd_dot(q - a, ab) / simd_dot(ab, ab)
                        let along = t * simd_length(ab)
                        let gap = simd_distance(q, a + ab * max(0, min(1, t)))
                        if along >= 0, along < 14, gap < 0.8 { value = 185 }
                        else if along >= 14, along <= 32, gap < 2 { value = 55 }
                        if simd_distance(q, b) < 6 { value = 240 }
                    }
                    out[y * width + x] = UInt8(max(0, min(255, value + noise() * 8)))
                }
            }
            return out
        }
    }

    func testDartsAreScoredInBoardSpaceWhileTheCameraShakesAndMoves() throws {
        var feed = CameraFeed()
        let scene = { (cx: Double, cy: Double, tilt: SIMD2<Double>) -> [Double] in [115, 0, cx, 0, 115, cy, tilt.x, tilt.y, 1] }
        var matrix = scene(150, 250, SIMD2(0.06, -0.04))
        let thrown: [SIMD2<Double>] = [SIMD2(0.02, -0.75), SIMD2(0.42, 0.42), SIMD2(-0.15, 0.3)]
        var darts: [SIMD2<Double>] = []
        var watch = DartWatch()
        var scored: [Dart] = []
        for step in 0..<34 {
            if step == 6 { darts.append(thrown[0]) }
            if step == 13 { matrix = scene(162, 241, SIMD2(0.08, -0.03)) }  // telefon se mezi šipkami pohne
            if step == 18 { darts.append(thrown[1]) }
            if step == 26 { darts.append(thrown[2]) }
            let shake = SIMD2(feed.noise(), feed.noise()) * 0.8
            let image = feed.frame(matrix, darts: darts, shake: shake)
            // Sledování terče: mapa s chybou pod pixel.
            let error = SIMD2(feed.noise(), feed.noise()) * 0.6
            let map = PlaneFit.multiply(
                [1 / Double(feed.width), 0, 0, 0, 1 / Double(feed.height), 0, 0, 0, 1],
                PlaneFit.multiply([1, 0, error.x, 0, 1, error.y, 0, 0, 1], matrix)
            )
            let luma = BoardGrid.sample(image, width: feed.width, height: feed.height, camera: map)
            let vanish = DartAxis.vanishingPoint(camera: map, aspect: Double(feed.width) / Double(feed.height))
            if let grid = watch.ingest(
                luma: luma, width: BoardGrid.size, height: BoardGrid.size, center: NormPoint(x: 0.5, y: 0.5),
                region: BoardGrid.mask, tolerant: true, toward: BoardGrid.towardTip(camera: map, vanish: vanish), map: map,
                accept: { simd_length(BoardGrid.board($0)) <= BoardGrid.watched }
            ) {
                let board = BoardGrid.board(grid)
                scored.append(BoardGeometry.hit(x: board.x, y: board.y))
                watch.confirm()
            }
            XCTAssertFalse(watch.disturbed, "krok \(step)")
        }
        XCTAssertEqual(scored.map(\.label), thrown.map { BoardGeometry.hit(x: $0.x, y: $0.y).label })
    }

    func testCameraPoseAgreesWithTheBoardMap() throws {
        let scene = Scene(rotation: 4, tilt: SIMD2(0.1, -0.06))
        let map = unitMap(scene)
        let pose = try XCTUnwrap(DartAxis.pose(camera: map, aspect: Double(scene.width) / Double(scene.height)))
        for point in [SIMD2(0.0, 0.0), SIMD2(0.6, -0.4), SIMD2(-0.9, 0.2)] {
            let seen = try XCTUnwrap(pose.image(point, height: 0))
            let mapped = try XCTUnwrap(PlaneFit.project(map, point))
            XCTAssertEqual(seen.x, mapped.x, accuracy: 1e-9)
            XCTAssertEqual(seen.y, mapped.y, accuracy: 1e-9)
            // Bod nad deskou se promítne dál od paty kamery; zpětně vyjde zase bod pod ním.
            let shadow = pose.footprint(point, height: BoardGrid.barrelHeight)
            let back = pose.base(ofFootprint: shadow, height: BoardGrid.barrelHeight)
            XCTAssertEqual(back.x, point.x, accuracy: 1e-9)
            XCTAssertEqual(back.y, point.y, accuracy: 1e-9)
            XCTAssertGreaterThan(simd_distance(shadow, pose.foot), simd_distance(point, pose.foot))
        }
    }

    func testSwingingFlightOfAScoredDartIsNotANewDart() {
        var watch = DartWatch()
        let size = 64
        let empty = [UInt8](repeating: 200, count: size * size)
        func board(_ darts: [(x: Int, y: Int, length: Int)]) -> [UInt8] {
            var frame = empty
            for dart in darts { for y in dart.y..<(dart.y + dart.length) { for x in dart.x..<(dart.x + 3) { frame[y * size + x] = 40 } } }
            return frame
        }
        let ingest = { (watch: inout DartWatch, luma: [UInt8]) in
            watch.ingest(luma: luma, width: size, height: size, center: NormPoint(x: 0.5, y: 0.5), tolerant: true, accept: { _ in true })
        }
        for _ in 0..<4 { _ = ingest(&watch, empty) }
        var hits: [NormPoint] = []
        // Šipka dopadne, chvíli kmitá (posune se o buňku sem a tam) a pak stojí.
        let frames = [board([(20, 10, 14)])] + Array(repeating: board([(20, 10, 14)]), count: 5)
            + [board([(21, 10, 15)]), board([(20, 10, 14)]), board([(21, 11, 14)])]
            + Array(repeating: board([(21, 11, 14)]), count: 10)
        for frame in frames {
            if let hit = ingest(&watch, frame) { hits.append(hit); watch.confirm() }
        }
        XCTAssertEqual(hits.count, 1)
        // Druhá šipka těsně vedle se zapíše.
        for _ in 0..<8 {
            if let hit = ingest(&watch, board([(21, 11, 14), (27, 12, 14)])) { hits.append(hit); watch.confirm() }
        }
        XCTAssertEqual(hits.count, 2)
    }

    private func printedNumbers(_ scene: Scene, values: [Int]) -> [BoardDetector.Number] {
        values.compactMap { value in
            guard let index = BoardGeometry.sectors.firstIndex(of: value) else { return nil }
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            let point = scene.normalized(boardX: cos(angle) * 1.15, boardY: sin(angle) * 1.15)
            return BoardDetector.Number(value: value, point: SIMD2(point.x, point.y))
        }
    }

    func testBoardNumbersTurnAMapThatSlippedBySegments() throws {
        let scene = Scene(rotation: 6, tilt: SIMD2(0.08, -0.05))
        let truth = unitMap(scene)
        for slip in [1, -1, 3] {
            let wrong = PlaneFit.multiply(truth, BoardRefiner.rotation(Double(slip) * 18 * .pi / 180))
            var labels = BoardLabels()
            let found = BoardLabels.offsets(printedNumbers(scene, values: [20, 1, 5, 18]), camera: wrong)
            let shift = try XCTUnwrap(labels.add(found), "posun \(slip)")
            let fixed = BoardLabels.relabel(wrong, by: shift)
            let mapper = BoardMapper(calibration: try XCTUnwrap(BoardCalibration.make(camera: fixed, cameraAspect: 1)?.cameraSpace))
            XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: -0.8)).segment, 20, "posun \(slip)")
            XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0.8, boardY: 0)).segment, 6, "posun \(slip)")
        }
    }

    func testBoardNumbersLeaveAGoodMapAloneDespiteAMisreadNumber() {
        let scene = Scene()
        var labels = BoardLabels()
        var numbers = printedNumbers(scene, values: [20, 1, 18])
        // „6“ přečtená tam, kde je 9: jedno chybné číslo mapu nesmí pootočit.
        if let nine = printedNumbers(scene, values: [9]).first { numbers.append(BoardDetector.Number(value: 6, point: nine.point)) }
        for _ in 0..<4 {
            XCTAssertNil(labels.add(BoardLabels.offsets(numbers, camera: unitMap(scene))))
        }
    }

    func testTipIsTheNarrowEndEvenAgainstTheGuessedDirection() throws {
        // Visící šipka: široká letka vlevo nahoře, úzké tělo s hrotem vpravo dole.
        var cells: [SIMD2<Double>] = []
        for step in 0..<30 {
            let along = Double(step)
            let center = SIMD2(10.0, 10.0) + SIMD2(0.6, 0.8) * along
            let half = step < 10 ? 4 : 1
            for side in -half...half { cells.append(center + SIMD2(-0.8, 0.6) * Double(side)) }
        }
        // Odhad směru ukazuje k letce (nahoru); tvar ho má přebít.
        let decided = try XCTUnwrap(DartBlobs.orientation(of: cells, toward: nil, bull: .zero, prior: { _ in SIMD2(0, -1) }))
        XCTAssertTrue(decided.sure)
        XCTAssertGreaterThan(simd_dot(decided.direction, SIMD2(0.6, 0.8)), 0.9)
    }

    func testVisionBoxesAreReadRelativeToTheRegionOfInterest() {
        // Ověřeno na Vision: s výřezem (0,4; 0,5; 0,6; 0,5) vrátí číslo ze skutečného místa (0,70; 0,75 zdola)
        // jako (0,498; 0,492) vůči výřezu.
        let roi = CGRect(x: 0.4, y: 0.5, width: 0.6, height: 0.5)
        let box = CGRect(x: 0.448, y: 0.442, width: 0.1, height: 0.1)
        let point = BoardFrameAnalyzer.imagePoint(box, in: roi)
        XCTAssertEqual(point.x, 0.699, accuracy: 0.002)
        XCTAssertEqual(point.y, 1 - 0.746, accuracy: 0.002)
    }

    func testBoardGridRoundTripsBoardPoints() {
        let point = SIMD2(0.31, -0.77)
        let back = BoardGrid.board(BoardGrid.grid(point))
        XCTAssertEqual(back.x, point.x, accuracy: 1e-12)
        XCTAssertEqual(back.y, point.y, accuracy: 1e-12)
        XCTAssertTrue(BoardGrid.mask[(BoardGrid.size / 2) * BoardGrid.size + BoardGrid.size / 2])
        XCTAssertFalse(BoardGrid.mask[0])
    }

    func testMotionOutsideTheBoardIsIgnored() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        var region = Array(repeating: false, count: 32 * 32)
        for y in 0..<32 { for x in 16..<32 { region[y * 32 + x] = true } }
        var outside = empty
        for y in 4...12 { outside[y * 32 + 5] = 200 }
        for _ in 0..<4 { _ = watch.ingest(luma: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), region: region, accept: { _ in true }) }
        for _ in 0..<8 {
            XCTAssertNil(watch.ingest(luma: outside, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), region: region, accept: { _ in true }))
        }
    }

    func testDartTipIsTheCellClosestToTheBull() {
        let width = 32
        let height = 32
        let empty = Array(repeating: UInt8(0), count: width * height)
        var current = empty
        for y in 4...12 { current[y * width + 16] = 80 }
        let tips = DartBlobs.tips(current: current, reference: empty, width: width, height: height, center: NormPoint(x: 0.5, y: 0.5))
        let tip = try! XCTUnwrap(tips.first)
        XCTAssertEqual(tip.x, 16.5 / 32, accuracy: 0.001)
        XCTAssertEqual(tip.y, 12.5 / 32, accuracy: 0.001)
    }

    func testWatchAcceptsADartOnlyAfterTheBoardIsStill() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        var thrown = empty
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        for _ in 0..<4 {
            XCTAssertNil(watch.ingest(luma: empty, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }))
        }
        XCTAssertFalse(watch.phaseIsSettling)
        var accepted: NormPoint?
        for _ in 0..<6 {
            accepted = watch.ingest(luma: thrown, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true }) ?? accepted
        }
        let point = try! XCTUnwrap(accepted)
        watch.confirm()
        XCTAssertEqual(watch.known.count, 1)
        XCTAssertEqual(point.x, 16.5 / 32, accuracy: 0.05)
        let again = watch.ingest(luma: thrown, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true })
        XCTAssertNil(again)
    }

    // MARK: Ruční kalibrace

    func testManualPointsMapEverySegmentOnATiltedBoard() throws {
        let scene = Scene(rotation: 11, tilt: SIMD2(0.15, -0.1))
        let points = CalibrationPoints.board.map { scene.normalized(boardX: $0.x, boardY: $0.y) }
        let camera = try XCTUnwrap(CalibrationPoints.camera(from: points))
        let calibration = try XCTUnwrap(BoardCalibration.make(camera: camera, cameraAspect: scene.frame.bufferAspect, calibratedAt: Date()))
        let mapper = BoardMapper(calibration: try XCTUnwrap(calibration.cameraSpace))
        for (index, segment) in BoardGeometry.sectors.enumerated() {
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            for (radius, multiplier) in [(0.8, 1), (0.606, 3), (0.976, 2), (0.3, 1)] as [(Double, Int)] {
                let seen = scene.normalized(boardX: cos(angle) * radius, boardY: sin(angle) * radius)
                XCTAssertEqual(mapper.dart(at: seen), Dart(segment, multiplier), "\(segment)x\(multiplier)")
            }
        }
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: 0)), Dart(25, 2))
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: -1.1)), .miss)
        XCTAssertLessThan(try XCTUnwrap(CalibrationPoints.bullMismatch(points)), 0.01)
        XCTAssertEqual(calibration.points?.count, 5)
    }

    func testManualCalibrationFitsAnyPreviewSize() throws {
        let scene = Scene(rotation: -6, tilt: SIMD2(0.08, 0.05))
        let points = CalibrationPoints.board.map { scene.normalized(boardX: $0.x, boardY: $0.y) }
        let camera = try XCTUnwrap(CalibrationPoints.camera(from: points))
        let saved = try XCTUnwrap(BoardCalibration.make(camera: camera, cameraAspect: scene.frame.bufferAspect, calibratedAt: Date()))
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: JSONEncoder().encode(saved))
        XCTAssertEqual(decoded.points, saved.points)
        for (width, height) in [(390.0, 844.0), (360.0, 360.0)] {
            let frame = VisionFrame(bufferWidth: Double(scene.width), bufferHeight: Double(scene.height), previewWidth: width, previewHeight: height)
            let mapper = BoardMapper(calibration: decoded.fitted(previewWidth: width, previewHeight: height))
            for (boardX, boardY, expected) in [(0.0, -0.8, Dart(20)), (0.606, 0.0, Dart(6, 3)), (0.0, 0.976, Dart(3, 2))] {
                XCTAssertEqual(mapper.dart(at: frame.previewPoint(scene.normalized(boardX: boardX, boardY: boardY))), expected)
            }
        }
    }

    func testManualPointsInWrongOrderAreRefused() {
        let scene = Scene()
        var points = CalibrationPoints.board.map { scene.normalized(boardX: $0.x, boardY: $0.y) }
        points.swapAt(1, 3)
        XCTAssertNil(CalibrationPoints.camera(from: points))
        XCTAssertFalse(ManualCheck(points: points).isReady)
    }

    func testMisplacedBullIsFlagged() {
        let scene = Scene()
        var points = CalibrationPoints.board.map { scene.normalized(boardX: $0.x, boardY: $0.y) }
        points[0] = scene.normalized(boardX: 0.2, boardY: 0.1)
        let check = ManualCheck(points: points)
        XCTAssertTrue(check.isReady)
        XCTAssertTrue(check.isWarning)
        XCTAssertGreaterThan(CalibrationPoints.bullMismatch(points) ?? 0, 0.15)
    }

    func testDefaultCircleIsAValidStart() {
        let points = CalibrationPoints.circle(center: NormPoint(x: 0.5, y: 0.5), radius: 0.3, aspect: 0.5625)
        XCTAssertNotNil(CalibrationPoints.camera(from: points))
        XCTAssertFalse(ManualCheck(points: points).isWarning)
    }

    // MARK: Automatika

    func testGlareOnTheDoubleDoesNotBreakTheSegments() throws {
        let scene = Scene()
        var image = scene.image()
        // Zelený kousek uprostřed červeného doublu 20: dvě falešné hranice.
        let inverse = PlaneFit.invert(scene.matrix)!
        for y in 0..<scene.height {
            for x in 0..<scene.width {
                guard let board = PlaneFit.project(inverse, SIMD2(Double(x) + 0.5, Double(y) + 0.5)) else { continue }
                let r = simd_length(board)
                let angle = atan2(board.y, board.x) * 180 / .pi
                if (0.95...1).contains(r) || (BoardGeometry.tripleInner...BoardGeometry.tripleOuter).contains(r), (-92.0...(-88.0)).contains(angle) {
                    image.cb[y * scene.width + x] = 90
                    image.cr[y * scene.width + x] = 70
                }
            }
        }
        let detection = try XCTUnwrap(BoardDetector.detect(image))
        XCTAssertEqual(detection.boundaries, 20)
        let calibration = try XCTUnwrap(BoardVision.solve(detection, frame: scene.frame)?.calibration)
        let mapper = BoardMapper(calibration: calibration)
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: -0.8)), Dart(20))
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0.606, boardY: 0)), Dart(6, 3))
    }

    // MARK: Sledování terče

    private func unitMap(_ scene: Scene) -> [Double] {
        PlaneFit.multiply([1 / Double(scene.width), 0, 0, 0, 1 / Double(scene.height), 0, 0, 0, 1], scene.matrix)
    }

    private func assertTracked(_ detection: BoardDetection?, _ scene: Scene, file: StaticString = #filePath, line: UInt = #line) throws {
        let detection = try XCTUnwrap(detection, file: file, line: line)
        XCTAssertTrue(detection.tracked, file: file, line: line)
        let calibration = try XCTUnwrap(BoardVision.solve(detection, frame: scene.frame)?.calibration, file: file, line: line)
        let mapper = BoardMapper(calibration: calibration)
        for (index, segment) in BoardGeometry.sectors.enumerated() {
            let angle = -Double.pi / 2 + Double(index) * Double.pi / 10
            for (radius, multiplier) in [(0.8, 1), (0.606, 3), (0.976, 2)] as [(Double, Int)] {
                let image = scene.normalized(boardX: cos(angle) * radius, boardY: sin(angle) * radius)
                XCTAssertEqual(mapper.dart(at: image), Dart(segment, multiplier), "\(segment)x\(multiplier)", file: file, line: line)
            }
        }
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: 0)), Dart(25, 2), file: file, line: line)
    }

    func testTrackingFollowsAShiftedAndTurnedCamera() throws {
        let calibrated = Scene(rotation: 2, tilt: SIMD2(0.1, -0.06))
        var moved = calibrated
        moved.center += SIMD2(14, -10)
        moved.rotation = -3
        moved.radius = 104
        moved.tilt = SIMD2(0.14, -0.1)
        try assertTracked(BoardRefiner.track(moved.image(), prior: unitMap(calibrated)), moved)
    }

    func testTrackingSurvivesDartsInTheBoard() throws {
        let calibrated = Scene()
        var moved = calibrated
        moved.center += SIMD2(-8, 6)
        var image = moved.image()
        // Letky šipek zakryjí kusy doublu a triplu.
        let inverse = PlaneFit.invert(moved.matrix)!
        let darts = [SIMD2(0.0, -0.97), SIMD2(0.6, 0.05), SIMD2(-0.3, -0.55), SIMD2(0.1, 0.98)]
        for y in 0..<moved.height {
            for x in 0..<moved.width {
                guard let board = PlaneFit.project(inverse, SIMD2(Double(x) + 0.5, Double(y) + 0.5)),
                      darts.contains(where: { simd_distance($0, board) < 0.07 }) else { continue }
                image.cb[y * moved.width + x] = 128
                image.cr[y * moved.width + x] = 128
            }
        }
        try assertTracked(BoardRefiner.track(image, prior: unitMap(calibrated)), moved)
    }

    func testTrackingKeepsTheNumbersOfThePreviousMap() throws {
        // Předchozí mapa má 20 o segment vedle. Sledování ji nepřehodí podle barev.
        let scene = Scene()
        let prior = PlaneFit.multiply(unitMap(scene), BoardRefiner.rotation(18 * .pi / 180))
        XCTAssertNil(BoardRefiner.track(scene.image(), prior: prior))
        let detection = try XCTUnwrap(BoardRefiner.track(scene.image(), prior: prior, flipped: true))
        let mapper = BoardMapper(calibration: try XCTUnwrap(BoardVision.solve(detection, frame: scene.frame)?.calibration))
        XCTAssertEqual(mapper.dart(at: scene.normalized(boardX: 0, boardY: -0.8)).segment, 5)
    }

    func testOppositeColourParityDoesNotFitAnUnchangedBoard() {
        // Mapa sedí přesně: s obrácenou paritou barev se na ni sledování nesmí chytit (o segment vedle).
        let scene = Scene(rotation: 3, tilt: SIMD2(0.08, -0.05))
        XCTAssertNotNil(BoardRefiner.track(scene.image(), prior: unitMap(scene), flipped: false))
        XCTAssertNil(BoardRefiner.track(scene.image(), prior: unitMap(scene), flipped: true))
    }

    func testTrackingGivesUpWithoutABoard() {
        let scene = Scene()
        let blank = ChromaImage(width: scene.width, height: scene.height,
                                cb: Array(repeating: 128, count: scene.width * scene.height),
                                cr: Array(repeating: 128, count: scene.width * scene.height))
        XCTAssertNil(BoardRefiner.track(blank, prior: unitMap(scene)))
    }

    func testFoundMapTakesTheNumbersFromTheSavedOne() throws {
        let scene = Scene()
        let saved = unitMap(scene)
        let turned = PlaneFit.multiply(saved, BoardRefiner.rotation(-54 * .pi / 180))
        let aligned = try XCTUnwrap(BoardRefiner.aligned(turned, to: saved))
        XCTAssertLessThan(aligned.deviation, 1e-6)
    }

    // MARK: Šipky

    func testWindowRoundTripsCameraPoints() throws {
        let scene = Scene()
        let camera = PlaneFit.multiply([1 / Double(scene.width), 0, 0, 0, 1 / Double(scene.height), 0, 0, 0, 1], scene.matrix)
        let window = try XCTUnwrap(LumaWindow.around(camera: camera))
        XCTAssertLessThan(window.rect.width, 1)
        let bull = try XCTUnwrap(PlaneFit.project(camera, .zero))
        let grid = window.grid(NormPoint(x: bull.x, y: bull.y))
        XCTAssertEqual(grid.x, 0.5, accuracy: 0.05)
        XCTAssertEqual(grid.y, 0.5, accuracy: 0.05)
        let back = window.camera(grid)
        XCTAssertEqual(back.x, bull.x, accuracy: 1e-9)
        XCTAssertEqual(back.y, bull.y, accuracy: 1e-9)
    }

    func testSecondDartRightNextToTheFirstIsCounted() throws {
        var watch = DartWatch()
        let size = 64
        let center = NormPoint(x: 0.5, y: 0.9)
        let empty = Array(repeating: UInt8(30), count: size * size)
        var first = empty
        for y in 10...24 { first[y * size + 30] = 200 }
        var second = first
        for y in 10...24 { second[y * size + 34] = 200 }
        let ingest = { (watch: inout DartWatch, luma: [UInt8]) -> NormPoint? in
            watch.ingest(luma: luma, width: size, height: size, center: center, vanish: NormPoint(x: 0.5, y: 1.4), accept: { _ in true })
        }
        for _ in 0..<4 { _ = ingest(&watch, empty) }
        var hits: [NormPoint] = []
        for _ in 0..<6 {
            if let hit = ingest(&watch, first) { hits.append(hit); watch.confirm() }
        }
        for _ in 0..<8 {
            if let hit = ingest(&watch, second) { hits.append(hit); watch.confirm() }
        }
        XCTAssertEqual(hits.count, 2)
        XCTAssertEqual(watch.known.count, 2)
        XCTAssertEqual(hits[0].x, 30.5 / 64, accuracy: 0.01)
        XCTAssertEqual(hits[1].x, 34.5 / 64, accuracy: 0.01)
        XCTAssertEqual(hits[1].y, 24.5 / 64, accuracy: 0.02)
    }

    func testTiltedDartUsesItsOwnAxisForTheTip() throws {
        let size = 64
        let empty = Array(repeating: UInt8(0), count: size * size)
        var current = empty
        // Šikmá šipka: od (20,10) k (32,34). Úběžník je pod ní, ale ne přesně v ose.
        for step in 0...24 {
            let x = 20 + step / 2
            let y = 10 + step
            current[y * size + x] = 120
            current[y * size + x + 1] = 120
        }
        let tips = DartBlobs.tips(current: current, reference: empty, width: size, height: size, center: NormPoint(x: 0.5, y: 0.5), vanish: NormPoint(x: 0.45, y: 1.5))
        let tip = try XCTUnwrap(tips.first)
        XCTAssertEqual(tip.x * 64, 33, accuracy: 1.2)
        XCTAssertEqual(tip.y * 64, 34.5, accuracy: 1.2)
    }

    func testBrokenShaftStaysOneDart() throws {
        let size = 64
        let empty = Array(repeating: UInt8(0), count: size * size)
        var current = empty
        for y in 8...16 { current[y * size + 30] = 150 }
        for y in 18...26 { current[y * size + 30] = 150 }
        let tips = DartBlobs.tips(current: current, reference: empty, width: size, height: size, center: NormPoint(x: 0.5, y: 0.9))
        XCTAssertEqual(tips.count, 1)
        XCTAssertEqual(try XCTUnwrap(tips.first).y * 64, 26.5, accuracy: 0.6)
    }

    func testRejectedDartIsAbsorbedIntoTheBoard() {
        var watch = DartWatch()
        let empty = Array(repeating: UInt8(20), count: 32 * 32)
        var thrown = empty
        for y in 4...12 { thrown[y * 32 + 16] = 200 }
        let ingest = { (watch: inout DartWatch, luma: [UInt8]) in
            watch.ingest(luma: luma, width: 32, height: 32, center: NormPoint(x: 0.5, y: 0.5), accept: { _ in true })
        }
        for _ in 0..<4 { _ = ingest(&watch, empty) }
        var latched = false
        for _ in 0..<6 where !latched { latched = ingest(&watch, thrown) != nil }
        XCTAssertTrue(latched)
        watch.reject()
        for _ in 0..<10 { XCTAssertNil(ingest(&watch, thrown)) }
        XCTAssertTrue(watch.known.isEmpty)
    }

    // MARK: Procento rozpoznání

    func testCleanBoardIsRecognisedWithHighScore() throws {
        let scene = Scene(rotation: 4, tilt: SIMD2(0.1, -0.05))
        let detection = try XCTUnwrap(BoardDetector.detect(scene.image()))
        XCTAssertGreaterThan(detection.score, 0.85)
        XCTAssertGreaterThanOrEqual(detection.points.count, 24)
        XCTAssertEqual(detection.points.count, detection.pointsFit.count)
        XCTAssertGreaterThan(Double(detection.pointsFit.filter { $0 }.count) / Double(detection.points.count), 0.9)
        let solution = try XCTUnwrap(scene.solve())
        XCTAssertEqual(solution.points.count, detection.points.count)
        // Body leží na doublu nebo triplu.
        let mapper = BoardMapper(calibration: try XCTUnwrap(solution.calibration))
        for item in solution.points where item.fits {
            let multiplier = mapper.dart(at: item.point).multiplier
            XCTAssertTrue(multiplier == 2 || multiplier == 3)
        }
    }

    func testTrackPercentClimbsWhileTheBoardIsSteadyAndDropsWhenLost() throws {
        let solution = try XCTUnwrap(Scene().solve())
        var track = BoardTrack()
        track.ingest(solution)
        let early = track.recognition.overall
        for _ in 0..<12 { track.ingest(solution) }
        XCTAssertGreaterThan(track.recognition.overall, early)
        XCTAssertGreaterThan(track.recognition.percent, 85)
        XCTAssertEqual(track.recognition.boundaries, 20)
        XCTAssertFalse(track.points.isEmpty)
        for _ in 0..<12 { track.ingest(nil) }
        XCTAssertLessThan(track.recognition.percent, 20)
        XCTAssertTrue(track.points.isEmpty)
    }

    func testManualQualityFollowsTheBull() {
        let scene = Scene()
        var points = CalibrationPoints.board.map { scene.normalized(boardX: $0.x, boardY: $0.y) }
        XCTAssertEqual(CalibrationPoints.quality(points) ?? 0, 1, accuracy: 0.05)
        points[0] = scene.normalized(boardX: 0.05, boardY: 0)
        let off = CalibrationPoints.quality(points) ?? 1
        XCTAssertLessThan(off, 0.6)
        points.swapAt(1, 3)
        XCTAssertNil(CalibrationPoints.quality(points))
    }

    func testQualityIsSavedWithTheCalibration() throws {
        var calibration = try XCTUnwrap(BoardCalibration.make(camera: [0.3, 0, 0.5, 0, 0.17, 0.45, 0, 0, 1], cameraAspect: 0.5625, calibratedAt: Date()))
        calibration.quality = 0.87
        calibration.isManual = true
        let decoded = try JSONDecoder().decode(BoardCalibration.self, from: JSONEncoder().encode(calibration)).sanitized()
        XCTAssertEqual(decoded.quality ?? 0, 0.87, accuracy: 1e-9)
        XCTAssertEqual(decoded.isManual, true)
        XCTAssertEqual(decoded.fitted(previewWidth: 300, previewHeight: 300).quality ?? 0, 0.87, accuracy: 1e-9)
    }
}

import XCTest
@testable import Dartiqo

/// Předvolby opravy hodu: pole nejblíž místu, kam šipka dopadla.
final class DartFixTests: XCTestCase {
    /// Bod desky na daném poloměru a úhlu. Nula stupňů je osa dvacítky, kladně po směru hodin.
    private func spot(radius: Double, degrees: Double) -> (x: Double, y: Double) {
        let angle = (degrees - 90) * Double.pi / 180
        return (radius * cos(angle), radius * sin(angle))
    }

    private func hit(radius: Double, degrees: Double) -> Dart {
        let point = spot(radius: radius, degrees: degrees)
        return BoardGeometry.hit(x: point.x, y: point.y)
    }

    func testAPointLiesInItsOwnFieldAndNowhereElse() {
        for radius in stride(from: 0.01, through: 1.2, by: 0.047) {
            for degrees in stride(from: 1.5, to: 360, by: 7) {
                let point = spot(radius: radius, degrees: degrees)
                let own = BoardGeometry.hit(x: point.x, y: point.y)
                XCTAssertEqual(BoardGeometry.distance(x: point.x, y: point.y, to: own), 0, accuracy: 1e-9, "\(own.label) \(radius) \(degrees)")
                for other in Dart.targets + [.miss] where other != own {
                    XCTAssertGreaterThan(BoardGeometry.distance(x: point.x, y: point.y, to: other), 0, "\(own.label) → \(other.label) \(radius) \(degrees)")
                }
            }
        }
    }

    func testDistanceToTheNeighbourIsTheGapToItsWire() {
        // Jednička, 2° za drátem od dvacítky, ve vnějším singlu.
        let point = spot(radius: 0.8, degrees: 11)
        XCTAssertEqual(BoardGeometry.distance(x: point.x, y: point.y, to: Dart(20)), 0.8 * sin(2 * Double.pi / 180), accuracy: 1e-9)
        // Dvacítka těsně nad triplem.
        let above = spot(radius: 0.65, degrees: 0)
        XCTAssertEqual(BoardGeometry.distance(x: above.x, y: above.y, to: Dart(20, 3)), 0.65 - BoardGeometry.tripleOuter, accuracy: 1e-9)
        XCTAssertEqual(BoardGeometry.distance(x: above.x, y: above.y, to: Dart(20, 2)), BoardGeometry.doubleInner - 0.65, accuracy: 1e-9)
    }

    func testADartNextToTheWireOffersTheFieldBehindItFirst() {
        let one = hit(radius: 0.8, degrees: 11)
        XCTAssertEqual(one, Dart(1))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: one).first, Dart(20))

        let five = hit(radius: 0.8, degrees: -10)
        XCTAssertEqual(five, Dart(5))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: five).first, Dart(20))
    }

    func testADartJustOutsideTheTrebleOffersTheTrebleFirst() {
        let single = hit(radius: 0.64, degrees: 0)
        XCTAssertEqual(single, Dart(20))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: single).first, Dart(20, 3))

        let treble = hit(radius: 0.6, degrees: 0)
        XCTAssertEqual(treble, Dart(20, 3))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: treble).first, Dart(20))
    }

    func testADartJustOutsideTheBoardOffersTheDoubleFirst() {
        let outside = hit(radius: 1.03, degrees: 18)
        XCTAssertEqual(outside, .miss)
        XCTAssertEqual(BoardGeometry.likelyFixes(for: outside).first, Dart(1, 2))
    }

    func testBullsOfferEachOther() {
        XCTAssertEqual(BoardGeometry.likelyFixes(for: hit(radius: 0.01, degrees: 40)).first, Dart(25))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: hit(radius: 0.045, degrees: 40)).first, Dart(25, 2))
    }

    func testAFieldWithoutAPlaceOffersItsNeighbours() {
        // Střed vnějšího singlu: nejblíž jsou oba sousedi, pak triple téhož čísla.
        let fixes = BoardGeometry.likelyFixes(for: Dart(1))
        XCTAssertEqual(Set(fixes.prefix(2)), [Dart(20), Dart(18)])
        XCTAssertEqual(fixes.last, Dart(1, 3))
        XCTAssertEqual(fixes.count, 3)
    }

    func testAFieldPickedByHandIsMeasuredFromWhereTheDartLanded() {
        // Hráč pole vybral sám (S20), hrot na fotce je ale těsně za drátem v jedničce.
        let tip = spot(radius: 0.8, degrees: 11)
        XCTAssertEqual(BoardGeometry.likelyFixes(for: Dart(20), landed: tip).first, Dart(1))
        // Hod mimo bez místa dopadu má díky hrotu co nabídnout.
        let outside = spot(radius: 1.03, degrees: 18)
        XCTAssertEqual(BoardGeometry.likelyFixes(for: .miss, landed: outside).first, Dart(1, 2))
        // Hod, který místo dopadu nese sám, se měří od něj.
        let one = hit(radius: 0.8, degrees: 11)
        let elsewhere = spot(radius: 0.3, degrees: 180)
        XCTAssertEqual(BoardGeometry.likelyFixes(for: one, landed: elsewhere), BoardGeometry.likelyFixes(for: one))
    }

    func testATypedDartOffersWhatItIsMostOftenMistakenFor() {
        // Treble bez místa dopadu: nejspíš to byl jen single téhož čísla.
        XCTAssertEqual(BoardGeometry.likelyFixes(for: Dart(20, 3)).first, Dart(20))
        // Double bez místa: single pod ním.
        XCTAssertEqual(BoardGeometry.likelyFixes(for: Dart(16, 2)).first, Dart(16))
        // Bully se pletou spolu.
        XCTAssertEqual(BoardGeometry.likelyFixes(for: Dart(25)).first, Dart(25, 2))
        XCTAssertEqual(BoardGeometry.likelyFixes(for: Dart(25, 2)).first, Dart(25))
    }

    func testFixesNeverRepeatTheRecordedFieldOrOfferAMiss() {
        for dart in Dart.targets {
            let fixes = BoardGeometry.likelyFixes(for: dart, limit: 5)
            XCTAssertEqual(fixes.count, 5, dart.label)
            XCTAssertFalse(fixes.contains(dart), dart.label)
            XCTAssertFalse(fixes.contains(.miss), dart.label)
            XCTAssertEqual(Set(fixes).count, fixes.count, dart.label)
        }
    }

    func testAMissWithoutAPlaceHasNothingToOffer() {
        XCTAssertTrue(BoardGeometry.likelyFixes(for: .miss).isEmpty)
    }

    func testFixesStayWithinTheNumbersTheGameScores() {
        let one = hit(radius: 0.8, degrees: 11)
        let fixes = BoardGeometry.likelyFixes(for: one, segments: [20, 19, 18, 25])
        XCTAssertEqual(fixes.first, Dart(20))
        XCTAssertTrue(fixes.allSatisfy { [20, 19, 18, 25].contains($0.segment) })
    }
}

import SwiftUI
import XCTest
@testable import Dartiqo

/// Rozložení podle velikosti okna. iPhone musí zůstat na dnešních hodnotách.
final class WideLayoutTests: XCTestCase {
    private let phones = [CGSize(width: 402, height: 780), CGSize(width: 440, height: 860), CGSize(width: 956, height: 390), CGSize(width: 874, height: 350)]
    private let landscapePads = [CGSize(width: 1210, height: 750), CGSize(width: 1133, height: 660), CGSize(width: 1376, height: 950)]
    private let portraitPads = [CGSize(width: 834, height: 1110), CGSize(width: 744, height: 1040), CGSize(width: 1032, height: 1290)]

    func testHomeFollowsTheWidth() {
        XCTAssertEqual(WideLayout.home(width: 402, tall: true), .phone)
        XCTAssertEqual(WideLayout.home(width: 699, tall: true), .phone)
        XCTAssertEqual(WideLayout.home(width: 700, tall: true), .tall)
        XCTAssertEqual(WideLayout.home(width: 1079, tall: true), .tall)
        XCTAssertEqual(WideLayout.home(width: 1080, tall: true), .wide)
    }

    func testPhoneOnItsSideKeepsOneColumn() {
        XCTAssertEqual(WideLayout.home(width: 956, tall: false), .phone)
        XCTAssertEqual(WideLayout.setupColumns(width: 956, tall: false), 1)
        XCTAssertFalse(WideLayout.isRoomy(CGSize(width: 956, height: 390)))
    }

    /// Po součtu kola nesmí ve velkém okně zbýt prázdná půlka. Telefon a úzké okno zůstávají beze změny.
    func testTotalPadStaysBetweenVisitsOnlyInARoomyWindow() {
        for players in 1...4 {
            for size in landscapePads + portraitPads {
                XCTAssertTrue(MatchLayoutMetrics(size: size, players: players).keepsTotalPad, "\(size) \(players)")
            }
            for size in phones + [CGSize(width: 400, height: 1110)] {
                XCTAssertFalse(MatchLayoutMetrics(size: size, players: players).keepsTotalPad, "\(size) \(players)")
            }
        }
    }

    /// Fantasy, Kariéra a Turnaje: vedle sebe jen v širokém okně, telefon nikdy.
    func testCardsStandSideBySideOnlyInAWideWindow() {
        for size in phones { XCTAssertEqual(WideLayout.page(width: size.width, tall: size.height >= WideLayout.tallEnough), .phone, "\(size)") }
        XCTAssertEqual(WideLayout.page(width: 744, tall: true), .tall)
        XCTAssertEqual(WideLayout.page(width: 834, tall: true), .tall)
        for size in landscapePads { XCTAssertEqual(WideLayout.page(width: size.width, tall: true), .wide, "\(size)") }
        XCTAssertEqual(WideLayout.page(width: 688, tall: true), .phone, "polovina okna ve Split View")
    }

    func testSetupSplitsOnlyOnAWideWindow() {
        XCTAssertEqual(WideLayout.setupColumns(width: 834, tall: true), 1)
        XCTAssertEqual(WideLayout.setupColumns(width: 900, tall: true), 2)
    }

    /// Seznam je široký aspoň jako telefon a detail vedle něj taky.
    func testListLeavesRoomForTheDetail() {
        for width: CGFloat in [744, 834, 1032, 1133, 1210, 1376] {
            let list = WideLayout.listColumn(width: width)
            XCTAssertGreaterThanOrEqual(list, 340)
            XCTAssertLessThanOrEqual(list, 400)
            XCTAssertGreaterThanOrEqual(width - list, 400, "\(width)")
        }
        XCTAssertGreaterThanOrEqual(WideLayout.listColumn(width: 834), 380, "na výšku se jména soupeřů nekrátí")
    }

    func testPhoneMatchKeepsTodaysSizes() {
        for size in phones {
            for players in 1...4 {
                let metrics = MatchLayoutMetrics(size: size, players: players)
                XCTAssertFalse(metrics.splits)
                XCTAssertEqual(metrics.scoreColumns, min(2, players))
                XCTAssertEqual(metrics.scoreFont, 72)
                XCTAssertEqual(metrics.scoreHeight, 80)
                XCTAssertNil(metrics.padRow)
                XCTAssertNil(metrics.boardSide)
            }
        }
    }

    func testLandscapePadPutsScoreBesideTheInput() {
        for size in landscapePads {
            let metrics = MatchLayoutMetrics(size: size, players: 2)
            XCTAssertTrue(metrics.splits)
            XCTAssertEqual(metrics.scoreColumns, 1, "dva hráči pod sebou mají větší číslice")
            XCTAssertGreaterThan(metrics.scoreFont, 130, "skóre se čte od čáry")
        }
    }

    func testPortraitPadStaysInOneColumnWithBiggerDigits() {
        for size in portraitPads {
            let metrics = MatchLayoutMetrics(size: size, players: 2)
            XCTAssertFalse(metrics.splits)
            XCTAssertGreaterThan(metrics.scoreFont, 100)
            XCTAssertGreaterThan(metrics.padRow ?? 0, 60)
        }
    }

    /// Tři číslice se vejdou celé, čtyři (1001) a BUST nejvýš na polovinu (`minimumScaleFactor`).
    func testDigitsFitTheirPanel() {
        for size in landscapePads + portraitPads {
            for players in 1...4 {
                let metrics = MatchLayoutMetrics(size: size, players: players)
                let room = metrics.scoreWidth / CGFloat(metrics.scoreColumns) - 32
                XCTAssertLessThanOrEqual(metrics.scoreFont * 0.66 * 3, room + 0.5, "\(size) \(players)")
                XCTAssertLessThanOrEqual(metrics.scoreFont * 0.5 * 0.7 * 4, room, "\(size) \(players)")
            }
        }
    }

    /// Číselník se v zápase neposouvá, takže se celý sloupec musí vejít nad spodní lištu.
    func testEverythingFitsWithoutScrolling() {
        for size in landscapePads + portraitPads {
            for players in 1...4 {
                let metrics = MatchLayoutMetrics(size: size, players: players)
                let rows = CGFloat((players + metrics.scoreColumns - 1) / metrics.scoreColumns)
                let panels = rows * (metrics.scoreHeight + MatchLayoutMetrics.panelChrome)
                let pad = (metrics.padRow ?? 44) * 6 + MatchLayoutMetrics.padGaps
                let bar = MatchLayoutMetrics.barHeight
                if metrics.splits {
                    XCTAssertLessThanOrEqual(panels + metrics.stripsHeight, size.height + 0.5, "\(size) \(players)")
                    XCTAssertLessThanOrEqual(pad + bar, size.height, "\(size) \(players)")
                } else {
                    XCTAssertLessThanOrEqual(panels + MatchLayoutMetrics.strips + pad + bar, size.height + 0.5, "\(size) \(players)")
                }
            }
        }
    }

    func testBoardFitsBesideTheScore() {
        for size in landscapePads {
            let metrics = MatchLayoutMetrics(size: size, players: 2)
            let side = metrics.boardSide ?? 0
            XCTAssertGreaterThan(side, 480)
            XCTAssertLessThanOrEqual(side + MatchLayoutMetrics.barHeight, size.height)
            XCTAssertLessThanOrEqual(side, metrics.inputWidth)
        }
    }

    /// Tabulka cricketu a další řádky uberou místo číslicím, ne spodní liště. Rozložení při tom smí
    /// hráče přeskládat vedle sebe, proto se hlídá velikost číslic a celková výška.
    func testExtraStripsShrinkTheDigits() {
        for size in landscapePads {
            for players in 1...4 {
                // Tabulka cricketu, viz `layoutMetrics` v zápase.
                let extra = 60 + 34 * CGFloat(players)
                let plain = MatchLayoutMetrics(size: size, players: players)
                let cricket = MatchLayoutMetrics(size: size, players: players, extra: extra)
                XCTAssertLessThanOrEqual(cricket.scoreFont, plain.scoreFont, "\(size) \(players)")
                XCTAssertGreaterThanOrEqual(cricket.scoreFont, 48)
                let rows = CGFloat((players + cricket.scoreColumns - 1) / cricket.scoreColumns)
                let panels = rows * (cricket.scoreHeight + MatchLayoutMetrics.panelChrome)
                XCTAssertLessThanOrEqual(panels + cricket.stripsHeight + extra, size.height + 0.5, "\(size) \(players)")
            }
        }
    }

    /// Panely pod sebou: výřez „na tahu“ musí být v panelu hráče, který opravdu hází.
    func testTurnMarkSitsOnTheActivePanel() {
        let card = CGRect(x: 0, y: 0, width: 600, height: 600)
        for (columns, players) in [(1, 2), (1, 3), (2, 3), (2, 4)] {
            let rows = (players + columns - 1) / columns
            let rowHeight = card.height / CGFloat(rows)
            for active in 0..<players {
                let shape = ScoreboardBottomCutout.beside(activeIndex: active, columns: columns, rows: rows)
                let path = shape.path(in: card)
                for row in 0..<rows {
                    let y = (CGFloat(row) + 0.5) * rowHeight
                    let left = !path.contains(CGPoint(x: 2, y: y))
                    let right = !path.contains(CGPoint(x: card.maxX - 2, y: y))
                    let hasTurn = active / columns == row
                    let onRight = columns == 1 || active % columns == 1
                    XCTAssertEqual(right, hasTurn && onRight, "\(columns) \(players) \(active) \(row)")
                    XCTAssertEqual(left, hasTurn && !onRight, "\(columns) \(players) \(active) \(row)")
                }
                XCTAssertTrue(path.contains(CGPoint(x: card.midX, y: card.maxY - 2)), "dole výřez není")
            }
        }
    }

    /// Telefon má značku dole jako dřív, iPad ji dá na bok, jen když jsou panely ve víc řadách.
    func testTurnMarkMovesToTheSideOnlyOnThePad() {
        for players in 1...4 {
            XCTAssertFalse(MatchLayoutMetrics(size: CGSize(width: 402, height: 778), players: players).marksRow)
            XCTAssertFalse(MatchLayoutMetrics(size: CGSize(width: 874, height: 381), players: players).marksRow)
            for size in landscapePads {
                let metrics = MatchLayoutMetrics(size: size, players: players)
                XCTAssertEqual(metrics.marksRow, players > metrics.scoreColumns, "\(size) \(players)")
            }
        }
    }
}

import SwiftUI
import XCTest
@testable import Dartiqo

/// Rozvržení Domů: velké Hrát a karty v řadách, které začínají i končí stejně.
final class HomeBoardTests: XCTestCase {
    private let all = Set(HomeItem.allCases)
    private let largeItems = Set(HomeItem.allCases).subtracting([.recentTitle, .moreTitle, .career])
    /// Volná výška pod lištou: iPad 11" na šířku a na výšku.
    private let landscape = (width: CGFloat(1210), height: CGFloat(708))
    private let portrait = (width: CGFloat(834), height: CGFloat(1084))

    /// Výšky, které karty v aplikaci přibližně potřebují.
    private func need(_ item: HomeItem, _ width: CGFloat) -> CGFloat {
        switch item {
        case .greeting: 76
        case .average: 88
        case .ranked: 100
        case .local: 60
        case .career: 84
        case .activity: 214
        case .recent: 216
        case .recentTitle, .moreTitle: 16
        default: 106
        }
    }

    private func plan(_ arrangement: HomeArrangement, _ size: (width: CGFloat, height: CGFloat), items: Set<HomeItem>? = nil) -> HomeBoard.Plan {
        HomeBoard.plan(arrangement, width: size.width, viewport: size.height, items: items ?? largeItems, height: need)
    }

    func testWidePlayIsTheBiggestCardWithRankedAndOnlineBeside() throws {
        let frames = plan(.wide, landscape).frames
        let local = try XCTUnwrap(frames[.local]), ranked = try XCTUnwrap(frames[.ranked]), online = try XCTUnwrap(frames[.online])
        for (item, frame) in frames where item != .local {
            XCTAssertGreaterThan(local.width * local.height, frame.width * frame.height * 1.5, "\(item)")
        }
        XCTAssertGreaterThan(ranked.minX, local.maxX)
        XCTAssertEqual(ranked.minY, local.minY, accuracy: 0.01)
        XCTAssertEqual(online.maxY, local.maxY, accuracy: 0.01)
        XCTAssertEqual(ranked.height, online.height, accuracy: 0.01)
    }

    func testWideFitsTheElevenInchPadWithoutScrolling() {
        XCTAssertLessThanOrEqual(plan(.wide, landscape).height, landscape.height)
        XCTAssertLessThanOrEqual(plan(.tall, portrait).height, portrait.height)
    }

    /// Řady nemají rozházené spodní hrany a sahají od kraje ke kraji.
    func testRowsLineUp() throws {
        for (arrangement, size) in [(HomeArrangement.wide, landscape), (.tall, portrait)] {
            let frames = plan(arrangement, size).frames
            let left = try XCTUnwrap(frames[.local]).minX
            XCTAssertEqual(left, HomeBoard.margin, accuracy: 0.01)
            let right = size.width - HomeBoard.margin
            XCTAssertEqual(try XCTUnwrap(frames[.average]).maxX, right, accuracy: 0.01)
            XCTAssertEqual(try XCTUnwrap(frames[.recent]).maxX, right, accuracy: 0.01)
            XCTAssertEqual(try XCTUnwrap(frames[.fantasy]).maxX, right, accuracy: 0.01)
            let bottom = try XCTUnwrap(frames[.recent]).maxY
            XCTAssertEqual(try XCTUnwrap(frames[.streak]).maxY, bottom, accuracy: 0.01)
            XCTAssertEqual(try XCTUnwrap(frames[arrangement == .wide ? .activity : .challenge]).maxY, bottom, accuracy: 0.01)
            let tiles = [HomeItem.training, .careerMode, .tournaments, .fantasy].compactMap { frames[$0] }
            XCTAssertEqual(Set(tiles.map { $0.height.rounded() }).count, 1)
            XCTAssertEqual(Set(tiles.map { $0.width.rounded() }).count, 1)
        }
    }

    func testCardsNeverOverlap() {
        let cases: [(HomeArrangement, (width: CGFloat, height: CGFloat))] = [
            (.wide, landscape), (.wide, (1133, 610)), (.wide, (1376, 920)),
            (.tall, portrait), (.tall, (744, 1000)), (.tall, (900, 500)), (.phone, (402, 0)), (.phone, (956, 0)),
        ]
        for (arrangement, size) in cases {
            for items in [largeItems, largeItems.union([.career])] {
                let used = arrangement == .phone ? items.union([.recentTitle, .moreTitle]) : items
                let result = plan(arrangement, size, items: used)
                XCTAssertEqual(Set(result.frames.keys), used, "\(arrangement) \(size)")
                let frames = Array(result.frames)
                for (index, a) in frames.enumerated() {
                    XCTAssertGreaterThanOrEqual(a.value.minX, 0)
                    XCTAssertLessThanOrEqual(a.value.maxX, size.width + 0.01)
                    XCTAssertLessThanOrEqual(a.value.maxY, result.height + 0.01)
                    XCTAssertGreaterThanOrEqual(a.value.height, need(a.key, a.value.width) - 0.01, "\(a.key) se do místa nevejde")
                    for b in frames.dropFirst(index + 1) {
                        XCTAssertFalse(a.value.insetBy(dx: 0.1, dy: 0.1).intersects(b.value.insetBy(dx: 0.1, dy: 0.1)), "\(a.key) přes \(b.key), \(arrangement) \(size)")
                    }
                }
            }
        }
    }

    /// Rozehraná kariéra je hned pod hlavními kartami a místo si vezme od Hrát lokálně.
    func testCareerSitsUnderThePlayCards() throws {
        let without = plan(.wide, (1376, 920)), with = plan(.wide, (1376, 920), items: largeItems.union([.career]))
        let career = try XCTUnwrap(with.frames[.career]), local = try XCTUnwrap(with.frames[.local])
        XCTAssertEqual(career.minY, local.maxY + HomeBoard.gap, accuracy: 0.01)
        XCTAssertEqual(career.maxY + HomeBoard.gap, try XCTUnwrap(with.frames[.training]).minY, accuracy: 0.01)
        XCTAssertLessThanOrEqual(local.height, try XCTUnwrap(without.frames[.local]).height)
    }

    /// Telefon: stejné pořadí a mezery jako dřív.
    func testPhoneKeepsItsColumn() throws {
        let frames = plan(.phone, (402, 0), items: all).frames
        let order: [HomeItem] = [.greeting, .average, .ranked, .local, .career, .activity, .recentTitle, .recent, .moreTitle, .training, .challenge, .online, .tournaments, .fantasy]
        let gaps: [CGFloat] = [2, 14, 14, 14, 34, 34, 12, 34, 12, 12, 12, 12, 12]
        for (index, gap) in gaps.enumerated() {
            let above = try XCTUnwrap(frames[order[index]]), below = try XCTUnwrap(frames[order[index + 1]])
            XCTAssertEqual(below.minY - above.maxY, gap, accuracy: 0.01, "\(order[index]) → \(order[index + 1])")
        }
        XCTAssertEqual(try XCTUnwrap(frames[.local]), CGRect(x: 20, y: try XCTUnwrap(frames[.ranked]).maxY + 14, width: 362, height: 60))
        XCTAssertEqual(try XCTUnwrap(frames[.streak]).minX - (try XCTUnwrap(frames[.challenge]).maxX), 12, accuracy: 0.01)
    }

    func testPhoneNeverChangesItsPage() {
        XCTAssertEqual(HomePage(size: CGSize(width: 402, height: 780), tall: true), HomePage())
        XCTAssertEqual(HomePage(size: CGSize(width: 956, height: 390), tall: false), HomePage())
        XCTAssertNotEqual(HomePage(size: CGSize(width: 834, height: 1110), tall: true), HomePage())
    }
}

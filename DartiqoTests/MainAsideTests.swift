import SwiftUI
import XCTest
@testable import Dartiqo

/// Velká část vlevo a sloupec karet vpravo.
@MainActor
final class MainAsideTests: XCTestCase {
    private final class Frames { var rects: [String: CGRect] = [:] }

    private struct Board: View {
        var wide: Bool
        var aside = true
        var frames: Frames

        var body: some View {
            MainAside(wide: wide) {
                block("rozpočet", 100).aside(aside)
                block("sestava", 400)
                block("rozbor", 50)
                block("kolo", 150).aside(aside)
            }
            .coordinateSpace(.named("board"))
        }

        private func block(_ name: String, _ height: CGFloat) -> some View {
            Color.red.frame(height: height)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("board")) } action: { frames.rects[name] = $0 }
        }
    }

    private func layout(width: CGFloat, wide: Bool, aside: Bool = true) -> [String: CGRect] {
        let frames = Frames()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 900))
        let host = UIHostingController(rootView: ScrollView { Board(wide: wide, aside: aside, frames: frames) }.ignoresSafeArea())
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        RunLoop.main.run(until: .now + 0.05)
        window.isHidden = true
        return frames.rects
    }

    func testColumnsLeaveTheBiggerPartToTheMain() {
        for width: CGFloat in [860, 1032, 1133, 1210, 1376, 1600] {
            let c = MainAside.columns(width: width, gap: 16)
            XCTAssertGreaterThanOrEqual(c.aside, 320, "\(width)")
            XCTAssertLessThanOrEqual(c.aside, 420, "\(width)")
            XCTAssertGreaterThan(c.main, c.aside * 1.4, "\(width)")
            XCTAssertLessThanOrEqual(c.main + 16 + c.aside, min(width, MainAside.widest), "\(width)")
        }
    }

    func testWidePutsCardsBesideTheMain() throws {
        let f = layout(width: 1210, wide: true)
        let main = try XCTUnwrap(f["sestava"]), budget = try XCTUnwrap(f["rozpočet"]), round = try XCTUnwrap(f["kolo"])
        XCTAssertEqual(main.minY, 0, accuracy: 0.5)
        XCTAssertEqual(budget.minY, 0, accuracy: 0.5)
        XCTAssertGreaterThan(budget.minX, main.maxX)
        XCTAssertEqual(round.minY, budget.maxY + 16, accuracy: 0.5, "karty vpravo jdou hned pod sebe")
        XCTAssertEqual(f["rozbor"]?.minY ?? 0, main.maxY + 16, accuracy: 0.5)
    }

    func testNarrowKeepsTheOrderOfTheCode() throws {
        let f = layout(width: 402, wide: false)
        let order = ["rozpočet", "sestava", "rozbor", "kolo"].compactMap { f[$0] }
        XCTAssertEqual(order.count, 4)
        for (a, b) in zip(order, order.dropFirst()) {
            XCTAssertEqual(b.minY, a.maxY + 16, accuracy: 0.5)
            XCTAssertEqual(b.width, 402, accuracy: 0.5)
        }
    }

    /// Na výšku stojí karty uprostřed, a stejně tak v širokém okně, když vpravo nic není.
    func testWithoutCardsBesideThereIsNoEmptyColumn() throws {
        for f in [layout(width: 834, wide: false), layout(width: 1210, wide: true, aside: false)] {
            let main = try XCTUnwrap(f["sestava"])
            XCTAssertEqual(main.width, WideLayout.readable, accuracy: 0.5)
            XCTAssertEqual(f["rozpočet"]?.minX ?? 0, main.minX, accuracy: 0.5)
        }
    }
}

import XCTest
@testable import SnowCore

final class SnowPileTests: XCTestCase {
    func testSingleDepositLandsWhereDropped() {
        var pile = SnowPile(width: 100)
        pile.add(atX: 50, amount: 1)
        XCTAssertEqual(pile.height(atX: 50), 1)
        XCTAssertEqual(pile.heights.reduce(0, +), 1)
    }

    func testSlopeStaysWithinMaxStepAndHeightIsCapped() {
        var pile = SnowPile(width: 400)
        for _ in 0..<5000 { pile.add(atX: 200, amount: 1) }
        for (a, b) in zip(pile.heights, pile.heights.dropFirst()) {
            XCTAssertLessThanOrEqual(abs(a - b), pile.maxStep + 1e-9)
        }
        XCTAssertLessThanOrEqual(pile.heights.max()!, pile.maxHeight)
        XCTAssertGreaterThan(pile.height(atX: 150), 0, "눈이 옆으로 퍼져야 한다")
    }

    func testOutOfRangeXClamps() {
        var pile = SnowPile(width: 100)
        pile.add(atX: -50, amount: 1)
        pile.add(atX: 9999, amount: 1)
        XCTAssertEqual(pile.heights.first, 1)
        XCTAssertEqual(pile.heights.last, 1)
    }

    func testBlockedColumnsNeverReceiveSnow() {
        var pile = SnowPile(width: 40)
        for i in 4..<10 { pile.blocked[i] = true }
        XCTAssertFalse(pile.add(atX: 20, amount: 1))
        for _ in 0..<500 { pile.add(atX: 2, amount: 1) }
        XCTAssertEqual(pile.heights[4..<10].max(), 0)
    }

    func testTaperKeepsEdgesThinner() {
        var pile = SnowPile(width: 200, maxHeight: 14, taper: 12)
        for x in stride(from: 0.0, to: 200, by: 1) { for _ in 0..<50 { pile.add(atX: x, amount: 1) } }
        XCTAssertLessThan(pile.heights.first!, pile.heights[25])
        XCTAssertLessThan(pile.heights.last!, pile.heights[25])
        XCTAssertLessThanOrEqual(pile.heights.max()!, 14)
    }

    func testShakeRemovesFractionAndReportsIt() {
        var pile = SnowPile(width: 40)
        for _ in 0..<20 { pile.add(atX: 20, amount: 1) }
        let before = pile.heights.reduce(0, +)
        let removed = pile.shake(fraction: 0.5).reduce(0, +)
        XCTAssertEqual(removed, before / 2, accuracy: 1e-9)
        XCTAssertEqual(pile.heights.reduce(0, +), before / 2, accuracy: 1e-9)
    }

    func testTakeNeverGoesBelowZero() {
        var pile = SnowPile(width: 40)
        pile.add(atX: 10, amount: 1)
        XCTAssertEqual(pile.take(atX: 10, amount: 0.4), 0.4, accuracy: 1e-9)
        XCTAssertEqual(pile.take(atX: 10, amount: 5), 0.6, accuracy: 1e-9)
        XCTAssertEqual(pile.height(atX: 10), 0)
    }

    func testClear() {
        var pile = SnowPile(width: 100)
        pile.add(atX: 10, amount: 1)
        pile.clear()
        XCTAssertEqual(pile.heights.max(), 0)
    }
}

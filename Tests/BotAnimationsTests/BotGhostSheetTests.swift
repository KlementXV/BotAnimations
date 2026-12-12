@testable import BotAnimations
import SwiftUI
import XCTest

final class BotGhostSheetTests: XCTestCase {
    private let rect = CGRect(x: 0, y: 0, width: 100, height: 100)

    func testGhostSheetMovesOnlyBelowTheHead() {
        let ghost = BotSilhouette.ghost
        XCTAssertTrue(ghost.isAnimated)
        XCTAssertFalse(BotSilhouette.orbit.isAnimated)

        let still = ghost.path(in: rect).boundingRect
        let atRest = ghost.path(in: rect, time: 0).boundingRect
        XCTAssertEqual(still, atRest)

        let head = CGPoint(x: 0.49, y: 0.08)
        XCTAssertEqual(BotSilhouette.clothWarp(head, time: 1.3), head)

        let hem = CGPoint(x: 0.55, y: 0.85)
        let moves = stride(from: 0.1, to: 3, by: 0.2).map { BotSilhouette.clothWarp(hem, time: $0) }
        let spreadY = (moves.map(\.y).max() ?? 0) - (moves.map(\.y).min() ?? 0)
        XCTAssertGreaterThan(spreadY, 0.03, "The hem should visibly ripple")
        XCTAssertLessThan(spreadY, 0.12, "The hem should stay close to its shape")
    }

    func testStillSilhouettesIgnoreTime() {
        let orbit = BotSilhouette.orbit
        XCTAssertEqual(orbit.path(in: rect).boundingRect, orbit.path(in: rect, time: 2.4).boundingRect)
    }
}

final class BotGhostSheetAmountTests: XCTestCase {
    func testSheetMotionScalesTheFlutter() {
        let hem = CGPoint(x: 0.55, y: 0.85)
        let base = BotSilhouette.clothWarp(hem, time: 0.7)
        let double = BotSilhouette.clothWarp(hem, time: 0.7, amount: 2)
        XCTAssertEqual(double.y - hem.y, 2 * (base.y - hem.y), accuracy: 1e-9)

        XCTAssertFalse(BotSilhouette.ghost(sheetMotion: 0).isAnimated)
        XCTAssertTrue(BotSilhouette.ghost(sheetMotion: 0.5).isAnimated)

        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let calm = BotSilhouette.ghost(sheetMotion: 0).path(in: rect, time: 1.3).boundingRect
        XCTAssertEqual(calm, BotSilhouette.ghost.path(in: rect).boundingRect)
    }
}

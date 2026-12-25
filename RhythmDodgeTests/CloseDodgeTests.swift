import XCTest
@testable import RhythmDodge

@MainActor
final class CloseDodgeTests: XCTestCase {
    private let block = Note(id: 0, kind: .obstacle, lane: .center, time: 2)
    private let contactStart = 2 - GameEngine.obstacleHalfWidth

    private var chart: Chart {
        Chart(notes: [block], approachTime: 1, duration: 5)
    }

    func testLeavingLateEarnsABonus() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: contactStart - 0.1)
        XCTAssertEqual(game.advance(to: 3), [.obstacleDodged(block, isClose: true)])
        XCTAssertEqual(game.board.closeDodges, 1)
        XCTAssertEqual(game.board.score, ScoreBoard.closeDodgePoints)
        XCTAssertEqual(game.board.combo, 0)
    }

    func testLeavingEarlyEarnsNothing() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: contactStart - GameEngine.closeDodgeWindow - 0.01)
        XCTAssertEqual(game.advance(to: 3), [.obstacleDodged(block)])
        XCTAssertEqual(game.board.closeDodges, 0)
        XCTAssertEqual(game.board.score, 0)
    }

    func testMovingBetweenOtherLanesEarnsNothing() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        _ = game.tap(.right, at: contactStart - 0.05)
        XCTAssertEqual(game.advance(to: 3), [.obstacleDodged(block)])
        XCTAssertEqual(game.board.closeDodges, 0)
    }

    func testTappingTheSameLaneAgainDoesNotCountAsLeaving() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        _ = game.tap(.left, at: contactStart - 0.05)
        XCTAssertEqual(game.advance(to: 3), [.obstacleDodged(block)])
    }

    func testBeingHitEarnsNothing() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: contactStart + 0.01)
        _ = game.advance(to: 3)
        XCTAssertEqual(game.board.obstacleHits, 1)
        XCTAssertEqual(game.board.closeDodges, 0)
        XCTAssertEqual(game.board.score, 0)
    }

    func testSceneCelebratesOnlyACloseDodge() {
        for (margin, expected) in [(0.1, true), (0.5, false)] {
            let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
            scene.update(10)
            scene.update(10 + contactStart - margin)
            scene.tap(.left, at: 10 + contactStart - margin)
            XCTAssertFalse(scene.showsCloseDodge)
            scene.update(12.2)
            XCTAssertEqual(scene.showsCloseDodge, expected, "\(margin)")
        }
    }
}

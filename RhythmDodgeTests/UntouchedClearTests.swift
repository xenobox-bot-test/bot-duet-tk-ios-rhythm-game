import XCTest
@testable import RhythmDodge

final class UntouchedClearTests: XCTestCase {
    private func board(dodges: Int, hits: Int = 0, blocks: Int = 0, misses: Int = 1) -> ScoreBoard {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        (0..<dodges).forEach { _ in board.recordDodge() }
        (0..<hits).forEach { _ in board.recordObstacleHit() }
        (0..<blocks).forEach { _ in board.recordBlockedObstacle() }
        (0..<misses).forEach { _ in board.record(.miss) }
        return board
    }

    private func result(_ board: ScoreBoard, cleared: Bool = true) -> GameResult {
        GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testEveryObstacleThatPassesIsCounted() {
        let walls = [
            Note(id: 0, kind: .obstacle, lane: .left, time: 1),
            Note(id: 1, kind: .obstacle, lane: .center, time: 2),
            Note(id: 2, kind: .obstacle, lane: .right, time: 3)
        ]
        var engine = GameEngine(chart: Chart(notes: walls, approachTime: 1, duration: 4))
        _ = engine.advance(to: 4)
        XCTAssertEqual(engine.board.dodgedObstacles, 2)
        XCTAssertEqual(engine.board.obstacleHits, 1)
    }

    func testDodgingEverythingIsPraised() {
        XCTAssertEqual(result(board(dodges: 34)).untouchedText, "장애물 34개를 모두 피했어요!")
        XCTAssertNil(result(board(dodges: 34), cleared: false).untouchedText)
        XCTAssertNil(result(board(dodges: 34, hits: 1)).untouchedText)
        XCTAssertNil(result(board(dodges: 34, blocks: 1)).untouchedText)
        XCTAssertNil(result(board(dodges: GameResult.untouchedMinimum - 1)).untouchedText)
    }

    func testAFullComboCountsWithoutTheExtraLine() {
        let full = result(board(dodges: 34, misses: 0))
        XCTAssertTrue(full.isFullCombo)
        XCTAssertTrue(full.isUntouched)
        XCTAssertNil(full.untouchedText)
    }

    func testPracticeAndEndlessDoNotCount() {
        var practice = result(board(dodges: 34))
        practice.isSection = true
        XCTAssertFalse(practice.isUntouched)
        var unranked = result(board(dodges: 34))
        unranked.isUnranked = true
        XCTAssertFalse(unranked.isUntouched)
        var endless = result(board(dodges: 34))
        endless.survivedSeconds = 60
        XCTAssertFalse(endless.isUntouched)
    }

    func testTenOfThemEarnAnAchievement() throws {
        var stats = PlayerStats()
        stats.add(result(board(dodges: 34, hits: 1)), seconds: 1)
        XCTAssertEqual(stats.untouchedClears, 0)
        for count in 1...10 {
            XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.untouched))
            stats.add(result(board(dodges: 34)), seconds: 1)
            XCTAssertEqual(stats.untouchedClears, count)
        }
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.untouched))
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.untouchedClears, 10)
    }
}

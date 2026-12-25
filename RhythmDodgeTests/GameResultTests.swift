import XCTest
@testable import RhythmDodge

final class GameResultTests: XCTestCase {
    private func result(
        perfect: Int = 0,
        good: Int = 0,
        miss: Int = 0,
        obstacleHits: Int = 0,
        cleared: Bool = true
    ) -> GameResult {
        var board = ScoreBoard()
        (0..<perfect).forEach { _ in board.record(.perfect) }
        (0..<good).forEach { _ in board.record(.good) }
        (0..<miss).forEach { _ in board.record(.miss) }
        (0..<obstacleHits).forEach { _ in board.recordObstacleHit() }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testPerfectRunIsRankS() {
        XCTAssertEqual(result(perfect: 20).rank, .s)
    }

    func testObstacleHitCapsTheRankAtA() {
        XCTAssertEqual(result(perfect: 20, obstacleHits: 1).rank, .a)
    }

    func testRankFollowsAccuracy() {
        XCTAssertEqual(result(perfect: 19, miss: 1).rank, .s)
        XCTAssertEqual(result(perfect: 17, miss: 3).rank, .a)
        XCTAssertEqual(result(perfect: 14, miss: 6).rank, .b)
        XCTAssertEqual(result(good: 20).rank, .c)
    }

    func testFailedRunIsAlwaysRankF() {
        XCTAssertEqual(result(perfect: 20, cleared: false).rank, .failed)
    }
}

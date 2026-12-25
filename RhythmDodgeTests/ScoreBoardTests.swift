import XCTest
@testable import RhythmDodge

final class ScoreBoardTests: XCTestCase {
    func testEveryFiftyInARowIsAMilestone() {
        XCTAssertNil(ScoreBoard.milestone(from: 48, to: 49))
        XCTAssertEqual(ScoreBoard.milestone(from: 49, to: 50), 50)
        XCTAssertNil(ScoreBoard.milestone(from: 50, to: 51))
        XCTAssertEqual(ScoreBoard.milestone(from: 98, to: 101), 100)
        XCTAssertNil(ScoreBoard.milestone(from: 100, to: 0))
        XCTAssertNil(ScoreBoard.milestone(from: 0, to: 0))
    }

    func testMultiplierGrowsWithCombo() {
        var board = ScoreBoard()
        for _ in 0..<10 {
            board.record(.perfect)
        }
        XCTAssertEqual(board.score, 10_000)
        XCTAssertEqual(board.multiplier, 2)
        board.record(.good)
        XCTAssertEqual(board.score, 11_200)
    }

    func testMultiplierIsCapped() {
        var board = ScoreBoard()
        for _ in 0..<80 {
            board.record(.perfect)
        }
        XCTAssertEqual(board.multiplier, 4)
    }

    func testMissBreaksComboButKeepsBest() {
        var board = ScoreBoard()
        board.record(.perfect)
        board.record(.good)
        board.record(.miss)
        XCTAssertEqual(board.combo, 0)
        XCTAssertEqual(board.maxCombo, 2)
        XCTAssertEqual(board.health, 92)
    }

    func testHealthStaysInRange() {
        var board = ScoreBoard()
        board.record(.perfect)
        XCTAssertEqual(board.health, 100)
        for _ in 0..<9 {
            board.recordObstacleHit()
        }
        XCTAssertEqual(board.health, 0)
        XCTAssertEqual(board.obstacleHits, 9)
    }

    func testChaseTextCountsDownToTheBest() {
        var board = ScoreBoard()
        XCTAssertNil(board.chaseText(best: 0))
        XCTAssertEqual(board.chaseText(best: 2000), "최고까지 \(2000.formatted())")
        board.record(.perfect)
        XCTAssertEqual(board.chaseText(best: 2000), "최고까지 \(1000.formatted())")
        board.record(.perfect)
        XCTAssertEqual(board.chaseText(best: 2000), "최고까지 0")
        board.record(.good)
        XCTAssertEqual(board.chaseText(best: 2000), "신기록 달성 중!")
    }

    func testDangerStartsAtLowHealthAndEndsAfterRecovering() {
        var board = ScoreBoard()
        for _ in 0..<3 {
            board.recordObstacleHit()
        }
        XCTAssertEqual(board.health, 40)
        XCTAssertFalse(board.isInDanger)
        board.recordObstacleHit()
        XCTAssertTrue(board.isInDanger)
        for _ in 0..<5 {
            board.record(.perfect)
        }
        XCTAssertEqual(board.health, ScoreBoard.dangerHealth)
        XCTAssertTrue(board.isInDanger)
        board.record(.good)
        XCTAssertFalse(board.isInDanger)
    }

    func testNoHealthIsNotDanger() {
        var board = ScoreBoard()
        for _ in 0..<5 {
            board.recordObstacleHit()
        }
        XCTAssertFalse(board.isInDanger)
    }

    func testAccuracy() {
        var board = ScoreBoard()
        XCTAssertEqual(board.accuracy, 0)
        board.record(.perfect)
        board.record(.good)
        board.record(.miss)
        board.record(.miss)
        XCTAssertEqual(board.accuracy, 0.4, accuracy: 0.0001)
    }
}

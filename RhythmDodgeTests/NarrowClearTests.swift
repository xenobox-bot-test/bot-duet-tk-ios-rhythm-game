import XCTest
@testable import RhythmDodge

final class NarrowClearTests: XCTestCase {
    private func board(hits: Int, recovers: Int = 0) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<hits).forEach { _ in board.recordObstacleHit() }
        (0..<recovers).forEach { _ in board.record(.perfect) }
        return board
    }

    private func result(_ board: ScoreBoard, cleared: Bool = true) -> GameResult {
        GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testTheLowestHealthIsRemembered() {
        let fresh = ScoreBoard()
        XCTAssertEqual(fresh.lowestHealth, fresh.health)
        let hurt = board(hits: 4)
        XCTAssertEqual(hurt.lowestHealth, hurt.health)
        let healed = board(hits: 4, recovers: 10)
        XCTAssertGreaterThan(healed.health, hurt.health)
        XCTAssertEqual(healed.lowestHealth, hurt.lowestHealth)
    }

    func testANarrowClearIsPraised() {
        let narrow = board(hits: 4, recovers: 10)
        XCTAssertEqual(result(narrow).narrowClearText, "체력이 \(narrow.lowestHealth)까지 떨어졌는데도 버텨 냈어요!")
        XCTAssertNil(result(narrow, cleared: false).narrowClearText)
        XCTAssertNil(result(board(hits: 1, recovers: 10)).narrowClearText)
    }

    func testFiveNarrowClearsEarnAnAchievement() {
        var stats = PlayerStats()
        stats.add(result(board(hits: 1)), seconds: 1)
        XCTAssertEqual(stats.narrowClears, 0)
        for count in 1...5 {
            XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.narrow))
            stats.add(result(board(hits: 4)), seconds: 1)
            XCTAssertEqual(stats.narrowClears, count)
        }
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.narrow))
    }

    func testPracticeIsNotANarrowClear() {
        var practice = result(board(hits: 4))
        XCTAssertNotNil(practice.narrowClearText)
        practice.isUnranked = true
        XCTAssertNil(practice.narrowClearText)
        practice.isUnranked = false
        practice.isSection = true
        XCTAssertNil(practice.narrowClearText)
    }
}

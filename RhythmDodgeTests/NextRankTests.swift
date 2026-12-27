import XCTest
@testable import RhythmDodge

@MainActor
final class NextRankTests: XCTestCase {
    private func result(perfects: Int, misses: Int, hits: Int = 0, cleared: Bool = true) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        (0..<hits).forEach { _ in board.recordObstacleHit() }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testRanksKeepTheirLimits() {
        XCTAssertEqual(result(perfects: 95, misses: 5).rank, .s)
        XCTAssertEqual(result(perfects: 95, misses: 5, hits: 1).rank, .a)
        XCTAssertEqual(result(perfects: 94, misses: 6).rank, .a)
        XCTAssertEqual(result(perfects: 85, misses: 15).rank, .a)
        XCTAssertEqual(result(perfects: 84, misses: 16).rank, .b)
        XCTAssertEqual(result(perfects: 70, misses: 30).rank, .b)
        XCTAssertEqual(result(perfects: 69, misses: 31).rank, .c)
        XCTAssertEqual(result(perfects: 0, misses: 10).rank, .c)
        XCTAssertEqual(result(perfects: 100, misses: 0, cleared: false).rank, .failed)
    }

    func testTheGapToTheNextRankIsShown() {
        XCTAssertEqual(result(perfects: 80, misses: 20).nextRankText, "A등급까지 정확도 5.0%p")
        XCTAssertEqual(result(perfects: 60, misses: 40).nextRankText, "B등급까지 정확도 10.0%p")
        XCTAssertEqual(result(perfects: 100, misses: 0, hits: 2).nextRankText, "장애물에 한 번도 안 부딪히면 S등급이에요")
        XCTAssertEqual(result(perfects: 9, misses: 1, hits: 1).nextRankText, "S등급까지 정확도 5.0%p, 부딪히지 않기")
    }

    func testTheBestRankFailuresAndEndlessGamesHaveNoGap() {
        XCTAssertNil(result(perfects: 100, misses: 0).nextRankText)
        XCTAssertNil(result(perfects: 100, misses: 0, cleared: false).nextRankText)
        var endless = result(perfects: 60, misses: 40)
        endless.survivedSeconds = 30
        XCTAssertNil(endless.nextRankText)
    }
}

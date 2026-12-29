import XCTest
@testable import RhythmDodge

@MainActor
final class PerfectStreakTests: XCTestCase {
    private func board(_ judgements: [Judgement]) -> ScoreBoard {
        var board = ScoreBoard()
        for judgement in judgements {
            board.record(judgement)
        }
        return board
    }

    func testOnlyPerfectsKeepTheStreakGoing() {
        let good = board(Array(repeating: .perfect, count: 6) + [.good, .perfect, .perfect])
        XCTAssertEqual(good.perfectStreak, 2)
        XCTAssertEqual(good.bestPerfectStreak, 6)
        XCTAssertEqual(good.combo, 9)
        XCTAssertEqual(board([.perfect, .miss]).perfectStreak, 0)
    }

    func testAnObstacleOrABrokenHoldEndsTheStreak() {
        var hit = board([.perfect, .perfect])
        hit.recordObstacleHit()
        XCTAssertEqual(hit.perfectStreak, 0)
        XCTAssertEqual(hit.bestPerfectStreak, 2)
        var broken = board([.perfect, .perfect])
        broken.recordHold(completed: false)
        XCTAssertEqual(broken.perfectStreak, 0)
        var held = board([.perfect, .perfect])
        held.recordHold(completed: true)
        XCTAssertEqual(held.perfectStreak, 2)
    }

    func testTheTextStartsAtFive() {
        XCTAssertNil(board(Array(repeating: .perfect, count: 4)).perfectStreakText)
        XCTAssertEqual(board(Array(repeating: .perfect, count: 5)).perfectStreakText, "Perfect 5번 연속")
    }

    func testTheLongestStreakIsKeptInTheStats() throws {
        var stats = PlayerStats()
        for count in [7, 3] {
            stats.add(
                GameResult(
                    song: Song.library[0],
                    difficulty: .easy,
                    cleared: true,
                    board: board(Array(repeating: .perfect, count: count))
                ),
                seconds: 1
            )
        }
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.bestPerfectStreak, 7)
    }
}

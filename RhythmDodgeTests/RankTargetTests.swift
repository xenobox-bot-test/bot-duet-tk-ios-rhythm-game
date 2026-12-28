import XCTest
@testable import RhythmDodge

@MainActor
final class RankTargetTests: XCTestCase {
    private func board(perfects: Int = 0, goods: Int = 0, misses: Int = 0, hits: Int = 0) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<goods).forEach { _ in board.record(.good, offset: 0.08) }
        (0..<misses).forEach { _ in board.record(.miss) }
        (0..<hits).forEach { _ in board.recordObstacleHit() }
        return board
    }

    func testTheRoomForMissesComesFromTheWholeSong() {
        XCTAssertEqual(RankTarget.s.missesLeft(for: board(), noteCount: 100), 5)
        XCTAssertEqual(RankTarget.a.missesLeft(for: board(), noteCount: 100), 15)
        XCTAssertEqual(RankTarget.b.missesLeft(for: board(), noteCount: 100), 30)
        XCTAssertNil(RankTarget.off.missesLeft(for: board(), noteCount: 100))
    }

    func testMissesAndGoodsUseUpTheRoom() {
        XCTAssertEqual(RankTarget.s.missesLeft(for: board(perfects: 10, misses: 2), noteCount: 100), 3)
        XCTAssertEqual(RankTarget.s.missesLeft(for: board(goods: 5), noteCount: 100), 3)
        XCTAssertEqual(RankTarget.s.missesLeft(for: board(misses: 5), noteCount: 100), 0)
        XCTAssertNil(RankTarget.s.missesLeft(for: board(misses: 6), noteCount: 100))
    }

    func testUsingAllTheRoomStillReachesTheRank() {
        for target in [RankTarget.b, .a, .s] {
            let left = target.missesLeft(for: board(), noteCount: 100) ?? 0
            XCTAssertEqual(board(perfects: 100 - left, misses: left).rank, target.rank)
            XCTAssertNotEqual(board(perfects: 99 - left, misses: left + 1).rank, target.rank)
        }
    }

    func testAnObstacleHitEndsTheChanceForSOnly() {
        XCTAssertNil(RankTarget.s.missesLeft(for: board(hits: 1), noteCount: 100))
        XCTAssertEqual(RankTarget.a.missesLeft(for: board(hits: 1), noteCount: 100), 15)
    }

    func testTheTextFollowsTheRoom() {
        XCTAssertEqual(RankTarget.a.text(for: board(), noteCount: 100), "목표 A등급 · 15번 더 놓쳐도 돼요")
        XCTAssertEqual(RankTarget.a.text(for: board(misses: 15), noteCount: 100), "목표 A등급 · 이제 놓치면 안 돼요")
        XCTAssertEqual(RankTarget.a.text(for: board(misses: 16), noteCount: 100), "목표 A등급은 다음 판에")
        XCTAssertNil(RankTarget.off.text(for: board(), noteCount: 100))
        XCTAssertNil(RankTarget.a.text(for: board(), noteCount: 0))
    }

    func testTheResultSaysWhenTheTargetIsReached() {
        func result(misses: Int, cleared: Bool = true) -> GameResult {
            GameResult(
                song: Song.library[0],
                difficulty: .normal,
                cleared: cleared,
                board: board(perfects: 100 - misses, misses: misses)
            )
        }
        XCTAssertEqual(RankTarget.a.resultText(for: result(misses: 10)), "목표 A등급 달성!")
        XCTAssertEqual(RankTarget.a.resultText(for: result(misses: 0)), "목표 A등급 달성!")
        XCTAssertNil(RankTarget.s.resultText(for: result(misses: 10)))
        XCTAssertNil(RankTarget.a.resultText(for: result(misses: 0, cleared: false)))
        XCTAssertNil(RankTarget.off.resultText(for: result(misses: 0)))
    }

    func testOnlyNotesAheadOfTheStartAreCounted() {
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 1),
            Note(id: 1, kind: .obstacle, lane: .center, time: 2),
            Note(id: 2, kind: .shield, lane: .right, time: 3),
            Note(id: 3, kind: .heart, lane: .left, time: 4)
        ]
        let chart = Chart(notes: notes, approachTime: 1, duration: 10)
        XCTAssertEqual(GameSession(chart: chart).noteCount, 3)
        XCTAssertEqual(GameSession(chart: chart, startTime: 2).noteCount, 2)
    }

    func testTheTargetIsRemembered() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.rankTarget, .off)
        settings.rankTarget = .s
        let saved = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(saved.rankTarget, .s)
    }
}

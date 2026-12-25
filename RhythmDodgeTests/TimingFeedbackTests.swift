import XCTest
@testable import RhythmDodge

@MainActor
final class TimingFeedbackTests: XCTestCase {
    private let notes = [
        Note(id: 0, kind: .beat, lane: .left, time: 1),
        Note(id: 1, kind: .beat, lane: .left, time: 2),
        Note(id: 2, kind: .beat, lane: .left, time: 3)
    ]

    private func result(_ board: ScoreBoard) -> GameResult {
        GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
    }

    func testOnlyGoodHitsSayEarlyOrLate() {
        var game = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 5))
        XCTAssertEqual(game.tap(.left, at: 0.9), [.judged(notes[0], .good, .early)])
        XCTAssertEqual(game.tap(.left, at: 2.02), [.judged(notes[1], .perfect)])
        XCTAssertEqual(game.tap(.left, at: 3.1), [.judged(notes[2], .good, .late)])
        XCTAssertEqual(game.board.earlyCount, 1)
        XCTAssertEqual(game.board.lateCount, 1)
        XCTAssertEqual(game.board.averageOffset ?? 0, 0.02 / 3, accuracy: 0.0001)
    }

    func testMissesDoNotChangeTheAverage() {
        var board = ScoreBoard()
        XCTAssertNil(board.averageOffset)
        board.record(.miss)
        XCTAssertNil(board.averageOffset)
        XCTAssertNil(result(board).timingSummary)
    }

    func testSummaryNamesTheDirection() {
        var early = ScoreBoard()
        early.record(.good, offset: -0.08)
        early.record(.perfect, offset: -0.02)
        XCTAssertEqual(result(early).timingSummary, "50ms 빠름")
        var late = ScoreBoard()
        late.record(.perfect, offset: 0.03)
        XCTAssertEqual(result(late).timingSummary, "30ms 느림")
        var exact = ScoreBoard()
        exact.record(.perfect, offset: 0.0001)
        XCTAssertEqual(result(exact).timingSummary, "정확함")
    }

    func testProgressFollowsTheSongAndStopsWhilePaused() {
        let session = GameSession(chart: Chart(notes: [], approachTime: 1, duration: 10))
        _ = session.frame(at: 0)
        XCTAssertEqual(session.progress, 0)
        _ = session.frame(at: 5)
        XCTAssertEqual(session.progress, 0.5, accuracy: 0.0001)
        session.pause()
        _ = session.frame(at: 8)
        XCTAssertEqual(session.progress, 0.5, accuracy: 0.0001)
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class FeverTests: XCTestCase {
    private func chargedBoard(at time: TimeInterval) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect, at: time) }
        return board
    }

    func testTwentyPerfectsStartTheFever() {
        var board = ScoreBoard()
        (0..<19).forEach { _ in board.record(.perfect, at: 5) }
        XCTAssertEqual(board.feverProgress, 0.95, accuracy: 0.001)
        XCTAssertFalse(board.isFever(at: 5))
        board.record(.perfect, at: 6)
        XCTAssertEqual(board.fevers, 1)
        XCTAssertEqual(board.feverProgress, 0)
        XCTAssertTrue(board.isFever(at: 13.9))
        XCTAssertFalse(board.isFever(at: 14))
    }

    func testPointsAreDoubledOnlyDuringTheFever() {
        var board = chargedBoard(at: 0)
        var before = board.score
        board.record(.perfect, at: 7)
        XCTAssertEqual(board.score - before, 6000)
        XCTAssertEqual(board.feverCharge, 0)
        before = board.score
        board.recordCloseDodge(at: 7.5)
        XCTAssertEqual(board.score - before, 2 * ScoreBoard.closeDodgePoints)
        before = board.score
        board.recordCloseDodge(at: 8)
        XCTAssertEqual(board.score - before, ScoreBoard.closeDodgePoints)
        before = board.score
        board.record(.perfect, at: 9)
        XCTAssertEqual(board.score - before, 3000)
        XCTAssertEqual(board.feverCharge, 2)
    }

    func testMistakesDrainTheCharge() {
        var board = ScoreBoard()
        (0..<8).forEach { _ in board.record(.perfect) }
        board.record(.miss)
        XCTAssertEqual(board.feverCharge, 6)
        board.recordObstacleHit()
        XCTAssertEqual(board.feverCharge, 0)
        board.record(.good)
        XCTAssertEqual(board.feverCharge, 1)
    }

    func testTheSessionShowsTheFeverWhileItLasts() {
        let notes = (0..<20).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.5) }
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 30), autoPlays: true)
        _ = session.frame(at: 0)
        _ = session.frame(at: 10.2)
        XCTAssertFalse(session.isFever)
        let events = session.frame(at: 10.6)
        XCTAssertEqual(events.filter { $0 == .feverStarted }.count, 1)
        XCTAssertTrue(session.isFever)
        _ = session.frame(at: 18.4)
        XCTAssertTrue(session.isFever)
        _ = session.frame(at: 18.6)
        XCTAssertFalse(session.isFever)
    }

    func testEverySongCanReachAFever() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let session = GameSession(chart: Chart(song: song, difficulty: difficulty), autoPlays: true)
                _ = session.frame(at: 0)
                _ = session.frame(at: session.chart.duration)
                XCTAssertGreaterThan(session.board.fevers, 0, "\(song.title) \(difficulty.title)")
            }
        }
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class ConfettiTests: XCTestCase {
    private func result(cleared: Bool = true, perfects: Int = 0, goods: Int = 0, misses: Int = 0) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<goods).forEach { _ in board.record(.good, offset: 0.08) }
        (0..<misses).forEach { _ in board.record(.miss) }
        return GameResult(song: Song.library[0], difficulty: .easy, cleared: cleared, board: board)
    }

    func testBetterRunsGetMoreConfetti() {
        let allPerfect = result(perfects: 10)
        let fullCombo = result(perfects: 9, goods: 1)
        var record = result(perfects: 9, misses: 1)
        XCTAssertEqual(record.confettiCount, 0)
        record.isNewRecord = true
        XCTAssertGreaterThan(record.confettiCount, 0)
        XCTAssertGreaterThan(fullCombo.confettiCount, record.confettiCount)
        XCTAssertGreaterThan(allPerfect.confettiCount, fullCombo.confettiCount)
    }

    func testFailedAndUnrecordedRunsGetNone() {
        var failed = result(cleared: false, perfects: 5, misses: 9)
        failed.isNewRecord = true
        XCTAssertEqual(failed.confettiCount, 0)
        failed.survivedSeconds = 40
        XCTAssertGreaterThan(failed.confettiCount, 0)
        var practice = result(perfects: 10)
        practice.isUnranked = true
        XCTAssertEqual(practice.confettiCount, 0)
    }

    func testEveryPieceFallsThroughTheScreenAndIsGoneAtTheEnd() throws {
        let confetti = Confetti(count: 120, seed: 5)
        XCTAssertEqual(confetti.pieces.count, 120)
        XCTAssertEqual(confetti, Confetti(count: 120, seed: 5))
        XCTAssertNotEqual(confetti, Confetti(count: 120, seed: 6))
        for piece in confetti.pieces {
            XCTAssertNil(Confetti.placement(of: piece, at: piece.delay - 0.01))
            let first = try XCTUnwrap(Confetti.placement(of: piece, at: piece.delay + 0.001))
            XCTAssertLessThan(first.y, 0)
            XCTAssertEqual(first.opacity, 1)
            let last = try XCTUnwrap(Confetti.placement(of: piece, at: piece.delay + piece.fall - 0.001))
            XCTAssertGreaterThan(last.y, 1)
            XCTAssertLessThan(last.opacity, 0.1)
            XCTAssertNil(Confetti.placement(of: piece, at: Confetti.duration + 0.001))
        }
    }

    func testNoPiecesWithoutACount() {
        XCTAssertTrue(Confetti(count: 0, seed: 1).pieces.isEmpty)
        XCTAssertTrue(Confetti(count: -3, seed: 1).pieces.isEmpty)
    }
}

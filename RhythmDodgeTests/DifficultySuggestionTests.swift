import XCTest
@testable import RhythmDodge

@MainActor
final class DifficultySuggestionTests: XCTestCase {
    private func result(
        _ difficulty: Difficulty,
        cleared: Bool = true,
        misses: Int = 0,
        progress: Double = 1,
        song: Song = Song.library[0]
    ) -> GameResult {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect) }
        (0..<misses).forEach { _ in board.record(.miss) }
        return GameResult(song: song, difficulty: difficulty, cleared: cleared, board: board, progress: progress)
    }

    func testRankSLeadsToTheNextDifficulty() {
        XCTAssertEqual(result(.easy).suggestedDifficulty, .normal)
        XCTAssertEqual(result(.normal).suggestedDifficulty, .hard)
        XCTAssertEqual(result(.hard).suggestedDifficulty, .master)
        XCTAssertNil(result(.master).suggestedDifficulty)
        XCTAssertNil(result(.easy, misses: 5).suggestedDifficulty)
    }

    func testAnEarlyFailureLeadsToAnEasierGame() {
        XCTAssertEqual(result(.master, cleared: false, progress: 0.25).suggestedDifficulty, .hard)
        XCTAssertEqual(result(.hard, cleared: false, progress: 0.25).suggestedDifficulty, .normal)
        XCTAssertEqual(result(.normal, cleared: false, progress: 0.5).suggestedDifficulty, .easy)
        XCTAssertNil(result(.easy, cleared: false, progress: 0.25).suggestedDifficulty)
        XCTAssertNil(result(.hard, cleared: false, progress: 0.75).suggestedDifficulty)
    }

    func testTheDailyAndUnrankedGamesSuggestNothing() {
        XCTAssertNil(result(.normal, song: DailyChallenge(date: .now).song).suggestedDifficulty)
        var unranked = result(.normal)
        unranked.isUnranked = true
        XCTAssertNil(unranked.suggestedDifficulty)
    }

    func testAcceptingKeepsTheSongAndChangesTheDifficulty() {
        let flow = AppFlow()
        flow.select(Song.library[2])
        flow.difficulty = .normal
        flow.start()
        flow.finish(cleared: false)
        flow.startCurrentSong(on: .easy)
        XCTAssertEqual(flow.song, Song.library[2])
        XCTAssertEqual(flow.difficulty, .easy)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.chart.notes, Chart(song: Song.library[2], difficulty: .easy).notes)
        flow.showSelection()
    }
}

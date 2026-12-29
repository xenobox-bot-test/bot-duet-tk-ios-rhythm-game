import XCTest
@testable import RhythmDodge

@MainActor
final class SongTrendTests: XCTestCase {
    private func result(_ song: Song, _ difficulty: Difficulty = .easy, perfects: Int) -> GameResult {
        var board = ScoreBoard()
        for index in 0..<10 {
            board.record(index < perfects ? .perfect : .miss, at: Double(index))
        }
        return GameResult(song: song, difficulty: difficulty, cleared: true, board: board)
    }

    func testEachSongAndDifficultyKeepsItsOwnAccuracies() throws {
        var stats = PlayerStats()
        let song = Song.library[2]
        for perfects in [5, 7, 9] {
            stats.add(result(song, perfects: perfects), seconds: 10)
        }
        stats.add(result(song, .hard, perfects: 4), seconds: 10)
        stats.add(result(try XCTUnwrap(song.turbo), perfects: 3), seconds: 10)
        let word = try XCTUnwrap(WordSong.song(for: "바다"))
        stats.add(result(word, perfects: 8), seconds: 10)
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.trend(of: song, on: .easy)?.accuracies, [0.5, 0.7, 0.9])
        XCTAssertNil(saved.trend(of: song, on: .hard))
        XCTAssertNil(saved.trend(of: song, on: .normal))
        for perfects in [4, 5] {
            stats.add(result(try XCTUnwrap(song.turbo), perfects: perfects), seconds: 10)
            stats.add(result(word, perfects: perfects), seconds: 10)
        }
        XCTAssertEqual(stats.trend(of: try XCTUnwrap(song.turbo), on: .easy)?.accuracies, [0.3, 0.4, 0.5])
        XCTAssertNil(stats.trend(of: word, on: .easy))
    }

    func testOnlyTheLastTenGamesAreKept() {
        var stats = PlayerStats()
        for perfects in Array(repeating: 1, count: 5) + Array(repeating: 6, count: 10) {
            stats.add(result(Song.library[0], perfects: perfects), seconds: 10)
        }
        XCTAssertEqual(
            stats.trend(of: Song.library[0], on: .easy)?.accuracies,
            Array(repeating: 0.6, count: SongTrend.limit)
        )
    }

    func testTheTextTellsHowTheAccuracyMoved() {
        XCTAssertNil(SongTrend(accuracies: [0.5, 0.9]))
        XCTAssertEqual(SongTrend(accuracies: [0.5, 0.4, 0.62])?.text, "최근 3판 사이 정확도가 12%p 올랐어요")
        XCTAssertEqual(SongTrend(accuracies: [0.9, 0.4, 0.85])?.text, "최근 3판 사이 정확도가 5%p 내려갔어요")
        XCTAssertEqual(SongTrend(accuracies: [0.9, 0.4, 0.902])?.text, "최근 3판 사이 정확도가 비슷해요")
    }
}

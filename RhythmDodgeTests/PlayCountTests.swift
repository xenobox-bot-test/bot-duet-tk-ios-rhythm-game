import XCTest
@testable import RhythmDodge

@MainActor
final class PlayCountTests: XCTestCase {
    private func result(_ song: Song, cleared: Bool = true) -> GameResult {
        GameResult(song: song, difficulty: .easy, cleared: cleared, board: ScoreBoard())
    }

    func testEveryPlayOfASongIsCounted() throws {
        var stats = PlayerStats()
        XCTAssertNil(stats.favorite)
        let song = Song.library[2]
        stats.add(result(song), seconds: 10)
        XCTAssertNil(stats.favorite)
        stats.add(result(song, cleared: false), seconds: 10)
        stats.add(result(try XCTUnwrap(song.turbo)), seconds: 10)
        stats.add(result(Song.library[0]), seconds: 10)
        stats.add(result(try XCTUnwrap(WordSong.song(for: "바다"))), seconds: 10)
        XCTAssertEqual(stats.plays, 5)
        XCTAssertEqual(stats.plays(of: song), 3)
        XCTAssertEqual(stats.plays(of: Song.library[1]), 0)
        XCTAssertEqual(stats.favorite?.song, song)
        XCTAssertEqual(stats.favorite?.plays, 3)
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.plays(of: song), 3)
    }

    func testTheListCanStartWithTheMostPlayedSong() {
        let counts = [Song.library[3].id: 5, Song.library[1].id: 2]
        let songs = SongOrder.mostPlayed.sorted(
            Song.library,
            isCleared: { _ in false },
            plays: { counts[$0.id] ?? 0 }
        )
        XCTAssertEqual(Array(songs.prefix(3)), [Song.library[3], Song.library[1], Song.library[0]])
        XCTAssertEqual(songs.count, Song.library.count)
    }
}

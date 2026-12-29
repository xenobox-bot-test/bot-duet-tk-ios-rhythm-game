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

    func testAccuracyIsAveragedForEachDifficulty() throws {
        var stats = PlayerStats()
        XCTAssertNil(stats.averageAccuracy(on: .easy))
        var perfect = ScoreBoard()
        perfect.record(.perfect)
        var missed = ScoreBoard()
        missed.record(.miss)
        for board in [perfect, missed] {
            let easy = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: board)
            stats.add(easy, seconds: 1)
        }
        stats.add(GameResult(song: Song.library[1], difficulty: .hard, cleared: true, board: perfect), seconds: 1)
        let average = try XCTUnwrap(stats.averageAccuracy(on: .easy))
        XCTAssertEqual(average, (perfect.accuracy + missed.accuracy) / 2, accuracy: 0.001)
        XCTAssertEqual(stats.averageAccuracy(on: .hard), perfect.accuracy)
        XCTAssertNil(stats.averageAccuracy(on: .normal))
    }

    func testTheLatestPlaysAreListedFirst() throws {
        var stats = PlayerStats()
        XCTAssertEqual(stats.recentPlays, [])
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        for index in 0..<12 {
            let song = Song.library[index]
            stats.remember(result(song, cleared: index != 11), on: start.addingTimeInterval(Double(index) * 60))
        }
        XCTAssertEqual(stats.recentPlays.count, RecentPlay.limit)
        let latest = try XCTUnwrap(stats.recentPlays.first)
        XCTAssertEqual(latest.title, "\(Song.library[11].title) · 쉬움")
        XCTAssertEqual(latest.rank, "F")
        XCTAssertEqual(latest.date, start.addingTimeInterval(660))
        XCTAssertEqual(stats.recentPlays.last?.title, "\(Song.library[2].title) · 쉬움")
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.recentPlays, stats.recentPlays)
    }

    func testTheListCanStartWithTheLatestSong() throws {
        var stats = PlayerStats()
        XCTAssertEqual(stats.recentSongIDs, [])
        let songs = Song.library
        stats.add(result(songs[4]), seconds: 10)
        stats.add(result(songs[2], cleared: false), seconds: 10)
        stats.add(result(songs[4]), seconds: 10)
        stats.add(result(try XCTUnwrap(songs[1].turbo)), seconds: 10)
        stats.add(result(try XCTUnwrap(WordSong.song(for: "바다"))), seconds: 10)
        XCTAssertEqual(stats.recentSongIDs, [songs[1].id, songs[4].id, songs[2].id])
        let sorted = SongOrder.recent.sorted(songs, isCleared: { _ in false }, recent: stats.recentSongIDs)
        XCTAssertEqual(Array(sorted.prefix(4)), [songs[1], songs[4], songs[2], songs[0]])
        XCTAssertEqual(Set(sorted).count, songs.count)
        XCTAssertEqual(SongOrder.recent.sorted(songs, isCleared: { _ in false }), songs)
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.recentSongIDs, stats.recentSongIDs)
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

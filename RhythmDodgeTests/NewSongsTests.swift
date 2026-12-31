import XCTest
@testable import RhythmDodge

@MainActor
final class NewSongsTests: XCTestCase {
    func testOnlyAFewUnplayedSongsAreMarked() {
        let library = Song.library
        let rare = Set(library.suffix(2).map(\.id))
        XCTAssertEqual(NewSongs.ids(plays: { rare.contains($0.id) ? 0 : 1 }, clears: { _ in 0 }), rare)
        XCTAssertEqual(NewSongs.ids(plays: { _ in 0 }, clears: { rare.contains($0.id) ? 0 : 1 }), rare)
        XCTAssertEqual(NewSongs.ids(plays: { _ in 0 }, clears: { _ in 0 }), [])
        XCTAssertEqual(NewSongs.ids(plays: { _ in 1 }, clears: { _ in 0 }), [])
    }

    func testPlayingASongTakesItsMarkAway() throws {
        let name = "new-songs-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let last = try XCTUnwrap(Song.library.last)
        var stats = PlayerStats()
        for song in Song.library.dropLast() {
            stats.add(GameResult(song: song, difficulty: .easy, cleared: false, board: ScoreBoard()), seconds: 1)
        }
        let store = PlayerStatsStore(defaults: defaults)
        store.save(stats)
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: store,
            missionStore: DailyMissionStore(defaults: defaults)
        )
        XCTAssertEqual(flow.newSongIDs, [last.id])
        flow.select(last)
        flow.start()
        flow.finish(cleared: false)
        XCTAssertEqual(flow.newSongIDs, [])
    }
}

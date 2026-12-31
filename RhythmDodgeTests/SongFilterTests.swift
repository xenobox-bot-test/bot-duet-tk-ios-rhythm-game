import XCTest
@testable import RhythmDodge

@MainActor
final class SongFilterTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "filter-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults)
            )
        )
    }

    func testEveryFilterShowsSomeSongs() {
        for filter in SongFilter.allCases {
            let songs = Song.library.filter(filter.includes)
            XCTAssertGreaterThan(songs.count, 1, filter.title)
            XCTAssertEqual(songs.count == Song.library.count, filter == .all, filter.title)
        }
        let moods = Song.library.filter(SongFilter.bright.includes).count + Song.library.filter(SongFilter.dark.includes).count
        XCTAssertEqual(moods, Song.library.count)
        XCTAssertTrue(Song.library.filter(SongFilter.waltz.includes).allSatisfy(\.isWaltz))
    }

    func testTheListAndTheRandomSongFollowTheFilter() throws {
        try withFlow { flow in
            XCTAssertEqual(flow.songs.count, Song.library.count)
            flow.songFilter = .waltz
            XCTAssertEqual(Set(flow.songs), Set(Song.library.filter(\.isWaltz)))
            for _ in 0..<10 {
                flow.selectRandom()
                XCTAssertTrue(flow.song.isWaltz)
            }
        }
    }

    func testTheNextSongStaysInsideTheFilter() throws {
        try withFlow { flow in
            flow.songFilter = .fast
            let first = try XCTUnwrap(flow.songs.first)
            flow.select(first)
            flow.start()
            XCTAssertEqual(flow.nextSong, flow.songs[1])
            flow.songFilter = .calm
            XCTAssertFalse(flow.songs.contains(first))
            XCTAssertEqual(flow.nextSong, flow.songs[0])
            flow.showSelection()
        }
    }
}

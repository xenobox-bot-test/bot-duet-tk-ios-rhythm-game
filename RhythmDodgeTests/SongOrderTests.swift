import XCTest
@testable import RhythmDodge

@MainActor
final class SongOrderTests: XCTestCase {
    private func withFlow(_ body: (UserDefaults, () -> AppFlow) throws -> Void) throws {
        let name = "order-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults) {
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults),
                selectionStore: SelectionStore(defaults: defaults)
            )
        }
    }

    private func clear(_ song: Song, in flow: AppFlow) throws {
        flow.select(song)
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("playing")
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
    }

    func testEveryOrderKeepsAllSongs() {
        for order in SongOrder.allCases {
            let songs = order.sorted(Song.library) { $0 == Song.library[0] }
            XCTAssertEqual(songs.count, Song.library.count)
            XCTAssertEqual(Set(songs), Set(Song.library))
        }
        let slowest = SongOrder.slowest.sorted(Song.library) { _ in false }.map(\.beatsPerMinute)
        XCTAssertEqual(slowest, slowest.sorted())
        let fastest = SongOrder.fastest.sorted(Song.library) { _ in false }.map(\.beatsPerMinute)
        XCTAssertEqual(fastest, slowest.reversed())
    }

    func testClearedSongsMoveBehindTheOthers() {
        let cleared = Set(Song.library.prefix(2))
        let songs = SongOrder.unfinished.sorted(Song.library, isCleared: cleared.contains)
        XCTAssertEqual(songs, Array(Song.library.dropFirst(2)) + Array(Song.library.prefix(2)))
    }

    func testTheOrderIsRememberedAndPinnedSongsStayOnTop() throws {
        try withFlow { defaults, makeFlow in
            let flow = makeFlow()
            XCTAssertEqual(flow.songOrder, .standard)
            flow.select(Song.library[2])
            flow.togglePin()
            flow.songOrder = .slowest
            XCTAssertEqual(flow.songs.first, Song.library[2])
            let rest = flow.songs.dropFirst().map(\.beatsPerMinute)
            XCTAssertEqual(rest, rest.sorted())
            XCTAssertEqual(makeFlow().songs, flow.songs)
            defaults.set("gone", forKey: "selection.order")
            XCTAssertEqual(makeFlow().songOrder, .standard)
        }
    }

    func testTheNextSongIsOneThatIsNotClearedYet() throws {
        try withFlow { _, makeFlow in
            let flow = makeFlow()
            flow.songOrder = .unfinished
            try clear(Song.library[1], in: flow)
            XCTAssertEqual(flow.nextSong, Song.library[2])
            try clear(Song.library[0], in: flow)
            XCTAssertEqual(flow.nextSong, Song.library[2])
            XCTAssertEqual(flow.songs.suffix(2), Song.library.prefix(2))
            flow.songOrder = .standard
            XCTAssertEqual(flow.nextSong, Song.library[1])
        }
    }

    func testNothingIsLeftWhenEverySongIsCleared() {
        XCTAssertNil(SongOrder.nextUnfinished(after: Song.library[0], in: Song.library) { _ in true })
        XCTAssertEqual(
            SongOrder.nextUnfinished(after: Song.library[Song.library.count - 1], in: Song.library) { _ in false },
            Song.library[0]
        )
    }
}

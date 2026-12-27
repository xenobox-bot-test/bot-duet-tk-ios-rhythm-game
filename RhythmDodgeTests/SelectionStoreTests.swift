import XCTest
@testable import RhythmDodge

@MainActor
final class SelectionStoreTests: XCTestCase {
    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "selection-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func makeFlow(_ defaults: UserDefaults) -> AppFlow {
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

    func testTheFirstLaunchStartsWithTheFirstSong() throws {
        try withDefaults { defaults in
            let flow = makeFlow(defaults)
            XCTAssertEqual(flow.song, Song.library[0])
            XCTAssertEqual(flow.difficulty, .normal)
        }
    }

    func testTheLastChoiceComesBack() throws {
        try withDefaults { defaults in
            let flow = makeFlow(defaults)
            flow.select(Song.library[3])
            flow.difficulty = .hard
            let next = makeFlow(defaults)
            XCTAssertEqual(next.song, Song.library[3])
            XCTAssertEqual(next.difficulty, .hard)
            XCTAssertNil(next.previewedSong)
        }
    }

    func testPinnedSongsComeFirstAndStayPinned() throws {
        try withDefaults { defaults in
            let flow = makeFlow(defaults)
            XCTAssertEqual(flow.songs, Song.library)
            flow.select(Song.library[4])
            flow.togglePin()
            flow.select(Song.library[2])
            flow.togglePin()
            XCTAssertEqual(flow.songs.prefix(3), [Song.library[2], Song.library[4], Song.library[0]])
            XCTAssertEqual(Set(flow.songs), Set(Song.library))
            XCTAssertEqual(makeFlow(defaults).songs, flow.songs)

            flow.start()
            XCTAssertEqual(flow.nextSong, Song.library[4])
            flow.togglePin()
            XCTAssertFalse(flow.isPinned(Song.library[2]))
            XCTAssertEqual(flow.songs.first, Song.library[4])
        }
    }

    func testMovingOnFromAResultIsRememberedToo() throws {
        try withDefaults { defaults in
            let flow = makeFlow(defaults)
            flow.start()
            flow.finish(cleared: false)
            flow.startNextSong()
            flow.finish(cleared: false)
            flow.startCurrentSong(on: .easy)
            flow.showSelection()
            let next = makeFlow(defaults)
            XCTAssertEqual(next.song, Song.library[1])
            XCTAssertEqual(next.difficulty, .easy)
        }
    }

    func testTheDailyAndUnknownSongsAreNotRemembered() throws {
        try withDefaults { defaults in
            let store = SelectionStore(defaults: defaults)
            store.save(Song.library[2])
            let flow = makeFlow(defaults)
            flow.startDaily()
            flow.showSelection()
            store.save(DailyChallenge(date: .now).song)
            XCTAssertEqual(store.song, Song.library[2])
            defaults.set("gone", forKey: "selection.song")
            defaults.set("gone", forKey: "selection.difficulty")
            XCTAssertNil(store.song)
            XCTAssertNil(store.difficulty)
            XCTAssertEqual(makeFlow(defaults).song, Song.library[0])
        }
    }
}

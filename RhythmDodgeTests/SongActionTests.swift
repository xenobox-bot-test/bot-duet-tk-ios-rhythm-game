import XCTest
@testable import RhythmDodge

@MainActor
final class SongActionTests: XCTestCase {
    func testTurboIsOfferedOnlyForClearedSongs() {
        XCTAssertEqual(SongAction.choices(isCleared: false, isPinned: false), [.start, .race, .demo, .pin])
        XCTAssertEqual(SongAction.choices(isCleared: true, isPinned: true), [.start, .turbo, .race, .demo, .unpin])
        XCTAssertEqual(
            SongAction.choices(isCleared: true, isPinned: false, hasBestRun: true),
            [.start, .turbo, .race, .demo, .best, .pin]
        )
        XCTAssertEqual(
            SongAction.choices(isCleared: false, isPinned: false, hasHardPart: true),
            [.start, .race, .demo, .hardPart, .pin]
        )
    }

    func testAnActionUsesTheSongThatWasHeld() throws {
        let name = "action-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
        let held = Song.library[4]
        flow.perform(.pin, on: held)
        XCTAssertEqual(flow.song, Song.library[0])
        XCTAssertEqual(flow.songs.first, held)
        XCTAssertEqual(flow.actions(for: held).last, .unpin)
        flow.perform(.unpin, on: held)
        XCTAssertFalse(flow.isPinned(held))
        flow.perform(.demo, on: held)
        guard case .playing(let demo) = flow.screen else {
            return XCTFail("expected a demo")
        }
        XCTAssertTrue(demo.isDemo)
        XCTAssertEqual(flow.song, held)
        flow.perform(.start, on: Song.library[2])
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertFalse(session.isDemo)
        XCTAssertEqual(session.intro?.title, Song.library[2].title)
    }
}

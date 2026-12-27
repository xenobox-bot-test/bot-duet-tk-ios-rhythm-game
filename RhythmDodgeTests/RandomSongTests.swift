import XCTest
@testable import RhythmDodge

@MainActor
final class RandomSongTests: XCTestCase {
    func testARandomPickIsAlwaysAnotherSong() throws {
        let name = "random-song-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        var picked: Set<String> = []
        for _ in 0..<60 {
            let before = flow.song
            flow.selectRandom()
            XCTAssertNotEqual(flow.song, before)
            XCTAssertTrue(Song.library.contains(flow.song))
            picked.insert(flow.song.id)
        }
        XCTAssertGreaterThan(picked.count, 3)
    }
}

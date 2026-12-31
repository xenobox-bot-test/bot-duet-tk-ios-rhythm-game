import XCTest
@testable import RhythmDodge

final class PlayOnTests: XCTestCase {
    private func result(cleared: Bool = true) -> GameResult {
        GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: ScoreBoard())
    }

    func testOnlyAClearedSongLeadsToTheNext() {
        XCTAssertTrue(result().canPlayOn)
        XCTAssertFalse(result(cleared: false).canPlayOn)
        var section = result()
        section.isSection = true
        XCTAssertFalse(section.canPlayOn)
        var unranked = result()
        unranked.isUnranked = true
        XCTAssertFalse(unranked.canPlayOn)
        var endless = result()
        endless.survivedSeconds = 90
        XCTAssertFalse(endless.canPlayOn)
    }

    func testTheSettingIsKept() throws {
        XCTAssertFalse(GameSettings().playsOn)
        var settings = GameSettings()
        settings.playsOn = true
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings)).playsOn)
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).playsOn)
        XCTAssertEqual(SettingsTopic.matching("다음 곡"), [.playOn])
        let toggle = try XCTUnwrap(SettingsTopic.playOn.toggle)
        XCTAssertTrue(settings[keyPath: toggle])
    }
}

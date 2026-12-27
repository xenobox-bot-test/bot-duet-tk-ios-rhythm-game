import XCTest
@testable import RhythmDodge

@MainActor
final class MirrorTests: XCTestCase {
    func testMirroringSwapsOnlyTheSides() {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .hard)
            let mirrored = chart.mirrored()
            XCTAssertNotEqual(mirrored, chart)
            XCTAssertEqual(mirrored.mirrored(), chart)
            XCTAssertEqual(mirrored.notes.map(\.time), chart.notes.map(\.time))
            XCTAssertEqual(mirrored.notes.map(\.kind), chart.notes.map(\.kind))
            for (left, right) in zip(chart.notes, mirrored.notes) {
                XCTAssertEqual(left.lane.rawValue + right.lane.rawValue, Lane.left.rawValue + Lane.right.rawValue)
            }
        }
    }

    func testTheSettingMirrorsTheSongAndKeepsTheRecord() throws {
        let name = "mirror-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        XCTAssertFalse(flow.settings.mirrorsLanes)
        flow.settings.mirrorsLanes = true
        XCTAssertTrue(SettingsStore(defaults: defaults).load().mirrorsLanes)
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("playing")
        }
        XCTAssertEqual(session.chart.notes, Chart(song: flow.song, difficulty: .normal).mirrored().notes)
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        XCTAssertEqual(session.board.count(of: .miss), 0)
        flow.finish(cleared: true)
        XCTAssertGreaterThan(store.best(for: flow.song, difficulty: .normal), 0)
        flow.showSelection()
    }
}

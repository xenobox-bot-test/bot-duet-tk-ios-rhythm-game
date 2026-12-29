import XCTest
@testable import RhythmDodge

@MainActor
final class WeakCourseTests: XCTestCase {
    func testTheThreeLowestSongsAreChosen() throws {
        let accuracies = [0: 0.9, 3: 0.5, 5: 0.7, 8: 0.6, 9: 0.95]
        let course = try XCTUnwrap(WeakCourse.course(on: .normal) { song in
            Song.library.firstIndex(of: song).flatMap { accuracies[$0] }
        })
        XCTAssertEqual(course.songs, [Song.library[3], Song.library[8], Song.library[5]])
        XCTAssertFalse(course.keepsRecord)
        XCTAssertTrue(Course.library.allSatisfy(\.keepsRecord))
    }

    func testTheCourseWaitsForThreePlayedSongs() throws {
        XCTAssertNil(WeakCourse.course(on: .easy) { $0 == Song.library[0] ? 0.4 : nil })
        let name = "weak-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        for song in Song.library.prefix(3) {
            XCTAssertNil(flow.weakCourse)
            flow.select(song)
            flow.start(autoPlays: true)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
        }
        XCTAssertEqual(flow.weakCourse.map { Set($0.songs) }, Set(Song.library.prefix(3)))
        flow.difficulty = flow.difficulty == .easy ? .hard : .easy
        XCTAssertNil(flow.weakCourse)
    }
}

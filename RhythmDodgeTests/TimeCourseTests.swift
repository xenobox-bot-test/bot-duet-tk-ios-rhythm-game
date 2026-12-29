import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class TimeCourseTests: XCTestCase {
    private func length(_ course: Course) -> TimeInterval {
        course.songs.reduce(0) { $0 + $1.length }
    }

    func testTheCourseFitsTheChosenTime() {
        for minutes in TimeCourse.choices {
            for seed in 0..<40 {
                let course = TimeCourse.course(minutes: minutes, recent: [], seed: UInt64(seed))
                XCTAssertEqual(length(course), Double(minutes * 60), accuracy: 40)
                XCTAssertEqual(Set(course.songIDs).count, course.songIDs.count)
                XCTAssertEqual(course.songs.map(\.beatsPerMinute), course.songs.map(\.beatsPerMinute).sorted())
                XCTAssertEqual(course.title, "\(minutes)분 코스")
            }
        }
    }

    func testRecentSongsAreLeftOutWhenThereIsAChoice() {
        let recent = Song.library.prefix(3).map(\.id)
        var lineups: Set<[String]> = []
        for seed in 0..<40 {
            let course = TimeCourse.course(minutes: 5, recent: recent, seed: UInt64(seed))
            XCTAssertTrue(Set(course.songIDs).isDisjoint(with: recent))
            lineups.insert(course.songIDs)
        }
        XCTAssertGreaterThan(lineups.count, 10)
    }

    func testTheTotalIsNotKeptButTheSongsAre() throws {
        let name = "minutes-\(UUID().uuidString)"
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
        let course = flow.timeCourse(minutes: 3, seed: 5)
        XCTAssertFalse(course.keepsRecord)
        XCTAssertTrue(Course.library.allSatisfy(\.keepsRecord))
        flow.start(course, autoPlays: true)
        for _ in course.songs {
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
        }
        guard case .course(let run) = flow.screen else {
            throw UnexpectedScreen()
        }
        XCTAssertTrue(run.isCleared)
        XCTAssertFalse(run.isNewRecord)
        XCTAssertEqual(run.recordText, "3분 코스 완주!")
        XCTAssertEqual(store.best(for: course, difficulty: run.difficulty), 0)
        XCTAssertGreaterThan(store.best(for: course.songs[0], difficulty: run.difficulty), 0)
    }
}

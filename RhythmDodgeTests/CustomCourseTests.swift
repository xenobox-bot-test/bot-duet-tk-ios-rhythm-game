import XCTest
@testable import RhythmDodge

@MainActor
final class CustomCourseTests: XCTestCase {
    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "custom-\(UUID().uuidString)"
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

    func testACourseNeedsThreeToSevenDifferentSongs() throws {
        let ids = Song.library.map(\.id)
        XCTAssertNil(CustomCourse.course(with: []))
        XCTAssertNil(CustomCourse.course(with: Array(ids.prefix(2))))
        XCTAssertNil(CustomCourse.course(with: Array(ids.prefix(8))))
        XCTAssertNil(CustomCourse.course(with: [ids[0], ids[1], ids[0]]))
        XCTAssertNil(CustomCourse.course(with: [ids[0], ids[1], "gone"]))
        let course = try XCTUnwrap(CustomCourse.course(with: [ids[4], ids[0], ids[2]]))
        XCTAssertEqual(course.songs, [Song.library[4], Song.library[0], Song.library[2]])
    }

    func testSongsAreAddedInOrderAndTakenOutAgain() {
        let ids = Song.library.map(\.id)
        var picked: [String] = []
        for id in ids.prefix(9) {
            picked = CustomCourse.toggling(id, in: picked)
        }
        XCTAssertEqual(picked, Array(ids.prefix(7)))
        picked = CustomCourse.toggling(ids[1], in: picked)
        picked = CustomCourse.toggling(ids[1], in: picked)
        XCTAssertEqual(picked, [ids[0]] + ids[2...6] + [ids[1]])
    }

    func testTheGuideCountsTheSongs() {
        let ids = Song.library.map(\.id)
        XCTAssertEqual(
            [0, 2, 3, 7].map { CustomCourse.guideText(for: Array(ids.prefix($0))) },
            ["3곡 더 골라 주세요", "1곡 더 골라 주세요", "3곡 · 약 2분 · 4곡 더 고를 수 있어요", "7곡 · 약 5분 · 모두 골랐어요"]
        )
        XCTAssertEqual(Song.library[0].lengthText, "42초")
        XCTAssertEqual(Song.library.first { $0.id == "thunder" }?.lengthText, "56초")
    }

    func testAnotherOrderHasItsOwnRecord() throws {
        let ids = Array(Song.library.map(\.id).prefix(3))
        let course = try XCTUnwrap(CustomCourse.course(with: ids))
        let reversed = try XCTUnwrap(CustomCourse.course(with: ids.reversed()))
        XCTAssertNotEqual(course.id, reversed.id)
        XCTAssertEqual(course.title, reversed.title)
        XCTAssertFalse(Course.library.contains { $0.id == course.id })
    }

    func testTheCourseIsRememberedAndPlayedInOrder() throws {
        try withDefaults { defaults in
            let ids = [Song.library[3].id, Song.library[1].id, Song.library[0].id]
            makeFlow(defaults).makeCustomCourse(of: ids, name: " 출근길 ")
            XCTAssertEqual(makeFlow(defaults).customCourseName, " 출근길 ")
            XCTAssertEqual(CustomCourse.title(from: makeFlow(defaults).customCourseName), "출근길")
            XCTAssertEqual(CustomCourse.title(from: "  "), CustomCourse.defaultTitle)
            XCTAssertEqual(CustomCourse.title(from: String(repeating: "가", count: 30)).count, CustomCourse.longestTitle)
            XCTAssertEqual(CustomCourse.course(with: ids, name: "산책")?.id, CustomCourse.course(with: ids)?.id)
            let flow = makeFlow(defaults)
            XCTAssertEqual(flow.customSongIDs, ids)
            let course = try XCTUnwrap(CustomCourse.course(with: flow.customSongIDs))
            flow.start(course, autoPlays: true)
            for song in course.songs {
                guard case .playing(let session) = flow.screen else {
                    return XCTFail("\(flow.screen)")
                }
                XCTAssertEqual(session.intro?.title, song.title)
                _ = session.frame(at: 0)
                _ = session.frame(at: session.chart.duration)
                flow.finish(cleared: true)
            }
            guard case .course(let run) = flow.screen else {
                return XCTFail("\(flow.screen)")
            }
            XCTAssertTrue(run.isCleared)
            XCTAssertEqual(flow.best(for: course), run.total)
        }
    }
}

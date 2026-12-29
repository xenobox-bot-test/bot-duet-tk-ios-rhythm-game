import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class CourseTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "course-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            ),
            store
        )
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func outcome(in flow: AppFlow) throws -> CourseRun {
        guard case .course(let run) = flow.screen else {
            throw UnexpectedScreen()
        }
        return run
    }

    private func playToTheEnd(_ flow: AppFlow) throws {
        let session = try game(in: flow)
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
    }

    func testEveryCourseHasDifferentSongs() {
        XCTAssertEqual(Set(Course.library.map(\.id)).count, Course.library.count)
        for course in Course.library {
            XCTAssertEqual(course.songs.count, course.songIDs.count, course.title)
            XCTAssertEqual(Set(course.songs).count, course.id == "marathon" ? 7 : 3, course.title)
        }
    }

    func testTheMarathonGoesFromSlowToFast() throws {
        let marathon = try XCTUnwrap(Course.library.first { $0.id == "marathon" })
        let tempos = marathon.songs.map(\.beatsPerMinute)
        XCTAssertEqual(tempos, tempos.sorted())
        XCTAssertEqual(marathon.lengthText, "7곡 · 약 6분")
        XCTAssertEqual(Course.library[0].lengthText, "3곡 · 약 2분")
    }

    func testTheLengthOfASongMatchesItsChart() {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .easy)
            XCTAssertEqual(song.length, chart.duration, accuracy: 4 * song.beatDuration, song.title)
        }
    }

    func testClearingEverySongSavesTheTotal() throws {
        try withFlow { flow, store in
            let course = Course.library[0]
            flow.difficulty = .easy
            flow.start(course, autoPlays: true)
            for (index, song) in course.songs.enumerated() {
                let session = try game(in: flow)
                XCTAssertEqual(session.intro?.title, song.title)
                let step = "산책 코스 \(index + 1)/3 · 쉬움"
                let detail = index == 0 ? step : "\(step)\n앞 곡 S등급 · 체력 100에서 시작"
                XCTAssertEqual(session.intro?.detail, detail)
                try playToTheEnd(flow)
            }
            let run = try outcome(in: flow)
            XCTAssertTrue(run.isCleared)
            XCTAssertTrue(run.isNewRecord)
            XCTAssertEqual(run.total, run.results.reduce(0) { $0 + $1.board.score })
            XCTAssertEqual(store.best(for: course, difficulty: .easy), run.total)
            XCTAssertEqual(store.best(for: course, difficulty: .normal), 0)
            XCTAssertEqual(flow.best(for: course), run.total)
            XCTAssertNotNil(store.bestRank(for: course.songs[1], difficulty: .easy))
            XCTAssertEqual(flow.stats.courseClears, 1)
            XCTAssertEqual(run.courseAchievements, [.course])
            XCTAssertEqual(run.results[0].newAchievements.contains(.firstClear), true)
            XCTAssertEqual(run.rewardText?.contains("새 모양: 다이아, 번개"), true)
            flow.restart()
            XCTAssertEqual(try game(in: flow).intro?.title, course.songs[0].title)
            flow.showSelection()
        }
    }

    func testHealthCarriesOverWithALittleRest() {
        var board = ScoreBoard()
        (0..<3).forEach { _ in board.recordObstacleHit() }
        XCTAssertEqual(board.health, 40)
        var run = CourseRun(course: Course.library[0], difficulty: .normal)
        XCTAssertEqual(run.health, 100)
        run.add(GameResult(song: run.course.songs[0], difficulty: .normal, cleared: true, board: board))
        XCTAssertEqual(run.health, 60)
        XCTAssertTrue(run.introText.hasSuffix("체력 60에서 시작"))
        XCTAssertEqual(run.nextSong, run.course.songs[1])
        XCTAssertEqual(ScoreBoard(rules: GameRules(startingHealth: run.health)).health, 60)
        run.add(GameResult(song: run.course.songs[1], difficulty: .normal, cleared: true, board: ScoreBoard()))
        XCTAssertEqual(run.health, 100)
    }

    func testTheWeakestSongCanBePlayedAlone() throws {
        try withFlow { flow, _ in
            let songs = Course.library[0].songs
            var run = CourseRun(course: Course.library[0], difficulty: .normal)
            for (song, misses) in zip(songs, [1, 9, 0]) {
                var board = ScoreBoard()
                (0..<10).forEach { _ in board.record(.perfect, offset: 0) }
                (0..<misses).forEach { _ in board.record(.miss) }
                XCTAssertNil(run.results.count < 2 ? run.weakestSong : nil)
                run.add(GameResult(song: song, difficulty: .normal, cleared: true, board: board))
            }
            XCTAssertEqual(run.weakestSong, songs[1])
            XCTAssertTrue(run.shareText.contains("산책 코스(보통) 완주"))
            XCTAssertTrue(run.shareText.contains("\(songs[2].title) S"))
            flow.startAlone(songs[1])
            XCTAssertEqual(try game(in: flow).intro?.title, songs[1].title)
            XCTAssertEqual(flow.song, songs[1])
            flow.showSelection()
        }
    }

    func testAFailureEndsTheCourseWithoutARecord() throws {
        try withFlow { flow, store in
            let course = Course.library[1]
            flow.start(course, autoPlays: true)
            try playToTheEnd(flow)
            _ = try game(in: flow)
            flow.finish(cleared: false)
            let run = try outcome(in: flow)
            XCTAssertFalse(run.isCleared)
            XCTAssertNil(run.nextSong)
            XCTAssertEqual(run.results.count, 2)
            XCTAssertEqual(run.recordText, "3곡을 모두 깨야 기록돼요")
            XCTAssertTrue(run.shareText.contains("1/3곡"))
            XCTAssertNil(CourseRun(course: course, difficulty: .normal).weakestSong)
            XCTAssertEqual(store.best(for: course, difficulty: .normal), 0)
        }
    }

    func testAFailedCourseCanGoOnWithoutARecord() throws {
        try withFlow { flow, store in
            let course = Course.library[1]
            flow.start(course, autoPlays: true)
            try playToTheEnd(flow)
            flow.finish(cleared: false)
            let failed = try outcome(in: flow)
            XCTAssertTrue(failed.canContinue)
            flow.continueCourse()
            let session = try game(in: flow)
            XCTAssertEqual(session.intro?.title, course.songs[1].title)
            XCTAssertEqual(session.board.health, ScoreBoard.maximumHealth)
            flow.finish(cleared: true)
            flow.finish(cleared: true)
            let run = try outcome(in: flow)
            XCTAssertTrue(run.isCleared)
            XCTAssertEqual(run.continues, 1)
            XCTAssertFalse(run.countsAsClear)
            XCTAssertFalse(run.canContinue)
            XCTAssertFalse(run.isNewRecord)
            XCTAssertEqual(run.recordText, "1번 이어서 완주 · 기록 안 됨")
            XCTAssertTrue(run.shareText.hasSuffix("1번 이어 하기"))
            XCTAssertEqual(store.best(for: course, difficulty: run.difficulty), 0)
            XCTAssertEqual(flow.stats.courseClears, 0)
            flow.continueCourse()
            XCTAssertEqual(try outcome(in: flow), run)
            flow.restart()
            XCTAssertEqual(try game(in: flow).intro?.title, course.songs[0].title)
            flow.showSelection()
        }
    }

    func testTheAverageAccuracyCoversEverySong() throws {
        var run = CourseRun(course: Course.library[0], difficulty: .normal)
        XCTAssertNil(run.averageAccuracy)
        for misses in [0, 10] {
            var board = ScoreBoard()
            (0..<10).forEach { _ in board.record(.perfect, offset: 0) }
            (0..<misses).forEach { _ in board.record(.miss) }
            run.add(GameResult(song: run.course.songs[0], difficulty: .normal, cleared: true, board: board))
        }
        XCTAssertEqual(try XCTUnwrap(run.averageAccuracy), 0.75, accuracy: 0.0001)
    }

    func testPlayingWithoutFailingIsNotRecorded() throws {
        try withFlow { flow, store in
            flow.settings.neverFails = true
            let course = Course.library[0]
            flow.start(course, autoPlays: true)
            for _ in course.songs {
                try playToTheEnd(flow)
            }
            let run = try outcome(in: flow)
            XCTAssertTrue(run.isUnranked)
            XCTAssertFalse(run.isNewRecord)
            XCTAssertEqual(store.best(for: course, difficulty: flow.difficulty), 0)
            XCTAssertEqual(flow.stats.courseClears, 0)
            XCTAssertEqual(run.courseAchievements, [])
        }
    }
}

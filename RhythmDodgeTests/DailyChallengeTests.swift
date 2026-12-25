import XCTest
@testable import RhythmDodge

@MainActor
final class DailyChallengeTests: XCTestCase {
    func testTheCardCountsDownToTheNextDay() throws {
        for (hour, minute, second, expected) in [
            (0, 0, 0, "24시간"), (17, 48, 0, "6시간 12분"), (23, 0, 0, "1시간"), (23, 0, 30, "1시간"),
            (23, 1, 0, "59분"), (23, 59, 59, "1분")
        ] {
            let parts = DateComponents(year: 2026, month: 12, day: 26, hour: hour, minute: minute, second: second)
            let date = try XCTUnwrap(DailyChallenge.calendar.date(from: parts))
            XCTAssertEqual(DailyChallenge.waitText(from: date), expected)
        }
    }

    private let calendar = DailyChallenge.calendar

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "daily-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    func testChallengeStaysTheSameAllDayAndChangesTomorrow() throws {
        let morning = DailyChallenge(date: try date(2026, 12, 25, hour: 1))
        let night = DailyChallenge(date: try date(2026, 12, 25, hour: 23))
        let tomorrow = DailyChallenge(date: try date(2026, 12, 26, hour: 0))
        XCTAssertEqual(morning, night)
        XCTAssertEqual(morning.day, 20_261_225)
        XCTAssertNotEqual(morning.song.id, tomorrow.song.id)
        XCTAssertNotEqual(
            Chart(song: morning.song, difficulty: .normal).notes,
            Chart(song: tomorrow.song, difficulty: .normal).notes
        )
    }

    func testAYearOfChallengesCanBeClearedPerfectly() throws {
        let start = try date(2027, 1, 1)
        for offset in 0..<365 {
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: start))
            let daily = DailyChallenge(date: day)
            let chart = Chart(song: daily.song, difficulty: daily.difficulty)
            var engine = GameEngine(chart: chart)
            for move in AutoPlayer(chart: chart).moves {
                _ = engine.tap(move.lane, at: move.time)
            }
            _ = engine.advance(to: chart.duration)
            XCTAssertEqual(engine.phase, .cleared, daily.song.id)
            XCTAssertEqual(engine.board.count(of: .miss), 0, daily.song.id)
            XCTAssertEqual(engine.board.obstacleHits, 0, daily.song.id)
            XCTAssertGreaterThanOrEqual(chart.notes.first?.time ?? 0, chart.approachTime, daily.song.id)
        }
    }

    func testStreakGrowsOncePerDayAcrossTheNewYear() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            let eve = try date(2026, 12, 31, hour: 23)
            let newYear = try date(2027, 1, 1, hour: 0)
            XCTAssertEqual(store.streak(on: eve), 0)
            store.recordClear(on: eve)
            store.recordClear(on: eve)
            XCTAssertEqual(store.streak(on: eve), 1)
            XCTAssertEqual(store.streak(on: newYear), 1)
            XCTAssertFalse(store.isCleared(on: newYear))
            store.recordClear(on: newYear)
            XCTAssertEqual(store.streak(on: newYear), 2)
        }
    }

    func testMissingADayResetsTheStreak() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            store.recordClear(on: try date(2026, 12, 25))
            let later = try date(2026, 12, 27)
            XCTAssertEqual(store.streak(on: later), 0)
            store.recordClear(on: later)
            XCTAssertEqual(store.streak(on: later), 1)
        }
    }

    func testTheLastSevenDaysAreRemembered() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            XCTAssertEqual(store.recentDays(endingOn: try date(2026, 12, 25)).filter(\.isCleared), [])
            for day in [20, 25, 26, 28] {
                store.recordClear(on: try date(2026, 12, day))
            }
            let week = store.recentDays(endingOn: try date(2026, 12, 28))
            XCTAssertEqual(week.map(\.day), Array(20_261_222...20_261_228))
            XCTAssertEqual(week.filter(\.isCleared).map(\.day), [20_261_225, 20_261_226, 20_261_228])
            let later = store.recentDays(endingOn: try date(2027, 1, 2))
            XCTAssertEqual(later.filter(\.isCleared).map(\.day), [20_261_228])
        }
    }

    func testFlyingToAnotherTimeZoneKeepsTheStreak() throws {
        try withDefaults { defaults in
            var seoul = Calendar(identifier: .gregorian)
            seoul.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Seoul"))
            var newYork = Calendar(identifier: .gregorian)
            newYork.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
            func noon(_ day: Int, in calendar: Calendar) throws -> Date {
                try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12)))
            }

            let home = DailyStreakStore(defaults: defaults, calendar: seoul)
            home.recordClear(on: try noon(24, in: seoul))
            home.recordClear(on: try noon(25, in: seoul))
            let away = DailyStreakStore(defaults: defaults, calendar: newYork)
            XCTAssertTrue(away.isCleared(on: try noon(25, in: newYork)))
            XCTAssertEqual(away.streak(on: try noon(26, in: newYork)), 2)
            away.recordClear(on: try noon(26, in: newYork))
            XCTAssertEqual(away.streak(on: try noon(26, in: newYork)), 3)
            XCTAssertEqual(
                away.recentDays(endingOn: try noon(26, in: newYork)).filter(\.isCleared).map(\.day),
                [20_261_224, 20_261_225, 20_261_226]
            )
        }
    }

    func testAStreakFromAnOlderVersionStillFillsTheWeek() throws {
        try withDefaults { defaults in
            let last = try date(2026, 12, 25)
            let start = DailyChallenge.calendar.startOfDay(for: last)
            defaults.set(start.timeIntervalSinceReferenceDate, forKey: "daily.last-day")
            defaults.set(3, forKey: "daily.streak")
            let store = DailyStreakStore(defaults: defaults)
            XCTAssertEqual(
                store.recentDays(endingOn: last).filter(\.isCleared).map(\.day),
                [20_261_223, 20_261_224, 20_261_225]
            )
            XCTAssertEqual(store.streak(on: last), 3)
            let next = try date(2026, 12, 26)
            store.recordClear(on: next)
            XCTAssertEqual(store.streak(on: next), 4)
        }
    }

    func testFlowRecordsTheDailyAndRestartsTheSameSong() throws {
        try withDefaults { defaults in
            let day = try date(2026, 12, 25)
            let flow = AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults)
            )
            let picked = flow.song
            flow.startDaily(on: day, autoPlays: true)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)

            let status = flow.dailyStatus(on: day)
            XCTAssertTrue(status.isCleared)
            XCTAssertEqual(status.streak, 1)
            XCTAssertEqual(status.week, [false, false, false, false, false, false, true])
            XCTAssertEqual(status.best, session.board.score)
            XCTAssertEqual(flow.song, picked)

            flow.restart()
            guard case .playing(let again) = flow.screen else {
                return XCTFail("expected a game")
            }
            XCTAssertEqual(again.chart, session.chart)
        }
    }

    func testAFailedDailyDoesNotCount() throws {
        try withDefaults { defaults in
            let day = try date(2026, 12, 25)
            let flow = AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults)
            )
            flow.startDaily(on: day)
            flow.finish(cleared: false)
            XCTAssertEqual(flow.dailyStatus(on: day).streak, 0)
            XCTAssertFalse(flow.dailyStatus(on: day).isCleared)
        }
    }
}

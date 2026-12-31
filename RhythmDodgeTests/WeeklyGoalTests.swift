import XCTest
@testable import RhythmDodge

@MainActor
final class WeeklyGoalTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func page(_ plays: [Int: Int], day: Int) throws -> PlayCalendar {
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: 12)))
        return PlayCalendar(plays: plays, endingOn: date, calendar: calendar)
    }

    func testTheTextCountsDownToTheGoal() throws {
        let page = try self.page([20_270_102: 5, 20_270_103: 1, 20_270_105: 4], day: 5)
        XCTAssertEqual(page.activeDaysThisWeek, 2)
        XCTAssertNil(WeeklyGoal.off.text(for: page))
        XCTAssertEqual(WeeklyGoal.two.text(for: page), "이번 주 목표 달성 · 2일 플레이")
        XCTAssertEqual(WeeklyGoal.three.text(for: page), "이번 주 2/3일 · 1일 더 하면 달성")
        XCTAssertEqual(WeeklyGoal.five.text(for: page), "이번 주 2/5일 · 3일 더 하면 달성")
        XCTAssertEqual(WeeklyGoal.everyDay.text(for: page), "이번 주 2/7일 · 일요일부터 다시 시작해요")
        XCTAssertEqual(WeeklyGoal.allCases.map { $0.isReached(in: page) }, [false, true, false, false, false])
    }

    func testTodayStillCountsUntilItIsPlayed() throws {
        XCTAssertEqual(try page([:], day: 9).openDaysThisWeek, 1)
        XCTAssertEqual(try page([20_270_109: 1], day: 9).openDaysThisWeek, 0)
        XCTAssertEqual(try page([:], day: 3).openDaysThisWeek, 7)
        XCTAssertEqual(try page([20_270_103: 2], day: 3).openDaysThisWeek, 6)
    }

    func testOnlyTheFirstGameOfADayTellsTheGoalAndTheStreak() throws {
        let name = "weekly-goal-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.settings.weeklyGoal = .two
        let sunday = try XCTUnwrap(
            DailyChallenge.calendar.date(from: DateComponents(year: 2027, month: 1, day: 3, hour: 12))
        )
        var reached: [Bool] = []
        var streaks: [String?] = []
        for day in [0, 0, 1, 1, 2, 7] {
            let date = try XCTUnwrap(DailyChallenge.calendar.date(byAdding: .day, value: day, to: sunday))
            flow.start(autoPlays: true)
            flow.finish(cleared: true, on: date)
            guard case .result(let result) = flow.screen else {
                return XCTFail("expected a result")
            }
            XCTAssertEqual(result.rewardText?.hasPrefix("이번 주 목표 달성") ?? false, result.reachesWeeklyGoal)
            reached.append(result.reachesWeeklyGoal)
            streaks.append(result.dayStreakText)
            flow.showSelection()
        }
        XCTAssertEqual(reached, [false, false, true, false, false, false])
        XCTAssertEqual(streaks, [nil, nil, "2일째 이어서 플레이 중이에요", nil, "3일째 이어서 플레이 중이에요", nil])
    }

    func testTheGoalIsKeptAndOldSettingsStillOpen() throws {
        var settings = GameSettings()
        settings.weeklyGoal = .five
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy.weeklyGoal, .five)
        let old = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"playsMusic":false,"weeklyGoal":4}"#.utf8))
        XCTAssertEqual(old.weeklyGoal, .off)
        XCTAssertFalse(old.playsMusic)
    }
}

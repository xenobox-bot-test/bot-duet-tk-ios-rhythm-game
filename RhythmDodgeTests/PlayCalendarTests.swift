import XCTest
@testable import RhythmDodge

@MainActor
final class PlayCalendarTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }

    func testTheLastWeekStopsAtToday() throws {
        let page = PlayCalendar(plays: [:], endingOn: try date(2027, 1, 6), calendar: calendar)
        XCTAssertEqual(page.weeks.count, 5)
        XCTAssertTrue(page.weeks.allSatisfy { $0.count == 7 })
        XCTAssertEqual(page.weeks[4].map { $0?.number }, [20_270_103, 20_270_104, 20_270_105, 20_270_106, nil, nil, nil])
        XCTAssertEqual(page.weeks[0].first??.number, 20_261_206)
        XCTAssertEqual(page.activeDays, 0)
    }

    func testPlaysOfOneDayAddUpAndOldDaysAreForgotten() throws {
        var plays: [Int: Int] = [:]
        plays = PlayCalendar.adding(try date(2026, 11, 1), to: plays, calendar: calendar)
        plays = PlayCalendar.adding(try date(2026, 12, 31), to: plays, calendar: calendar)
        plays = PlayCalendar.adding(try date(2027, 1, 1), to: plays, calendar: calendar)
        plays = PlayCalendar.adding(try date(2027, 1, 1), to: plays, calendar: calendar)
        XCTAssertEqual(plays, [20_261_231: 1, 20_270_101: 2])
        let page = PlayCalendar(plays: plays, endingOn: try date(2027, 1, 2), calendar: calendar)
        XCTAssertEqual(page.weeks[4].compactMap { $0?.plays }, [0, 0, 0, 0, 1, 2, 0])
        XCTAssertEqual(page.summary, "최근 5주 가운데 2일 플레이")
    }

    func testThisWeekIsComparedWithTheSameDaysOfLastWeek() throws {
        let today = try date(2027, 1, 5)
        func text(_ plays: [Int: Int]) -> String {
            PlayCalendar(plays: plays, endingOn: today, calendar: calendar).weekText
        }
        XCTAssertEqual(
            text([20_261_227: 1, 20_261_229: 1, 20_261_230: 9, 20_270_103: 2, 20_270_105: 3]),
            "이번 주 5판 · 지난주 이맘때보다 3판 많아요"
        )
        XCTAssertEqual(text([20_261_228: 4, 20_270_104: 1]), "이번 주 1판 · 지난주 이맘때는 4판이었어요")
        XCTAssertEqual(text([20_261_228: 2, 20_270_104: 2]), "이번 주 2판 · 지난주 이맘때와 같아요")
    }

    func testDaysInARowAreCountedAcrossTheNewYear() throws {
        func page(_ plays: [Int: Int]) throws -> PlayCalendar {
            PlayCalendar(plays: plays, endingOn: try date(2027, 1, 2), calendar: calendar)
        }
        let played = try page([20_261_229: 4, 20_261_231: 1, 20_270_101: 2, 20_270_102: 1])
        XCTAssertEqual(played.streak, 3)
        XCTAssertEqual(played.streakText, "3일째 이어서 플레이 중이에요")
        let waiting = try page([20_261_231: 1, 20_270_101: 2])
        XCTAssertFalse(waiting.hasPlayedToday)
        XCTAssertEqual(waiting.streak, 2)
        XCTAssertEqual(waiting.streakText, "오늘 한 판 하면 3일째 이어져요")
    }

    func testOneDayOrABrokenRunIsNotAStreak() throws {
        let today = try date(2027, 1, 2)
        for plays in [[:], [20_270_102: 5], [20_270_101: 1], [20_261_230: 1, 20_261_231: 1]] as [[Int: Int]] {
            XCTAssertNil(PlayCalendar(plays: plays, endingOn: today, calendar: calendar).streakText)
        }
    }

    func testAFullCalendarOnlySaysAtLeast() throws {
        let today = try date(2027, 1, 2)
        var plays: [Int: Int] = [:]
        for offset in (1..<40).reversed() {
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: -offset, to: today))
            plays = PlayCalendar.adding(day, to: plays, calendar: calendar)
        }
        let waiting = PlayCalendar(plays: plays, endingOn: today, calendar: calendar)
        XCTAssertEqual(waiting.streakText, "오늘도 한 판 하면 계속 이어져요")
        plays = PlayCalendar.adding(today, to: plays, calendar: calendar)
        let played = PlayCalendar(plays: plays, endingOn: today, calendar: calendar)
        XCTAssertEqual(played.streakText, "35일 이상 이어서 플레이 중이에요")
    }

    func testTheLongestStreakIsKeptAndEarnsAnAchievement() throws {
        var stats = PlayerStats()
        XCTAssertEqual(stats.bestDayStreak, 0)
        for day in 1...13 {
            stats.addPlay(on: try date(2027, 1, day), calendar: calendar)
            stats.addPlay(on: try date(2027, 1, day), calendar: calendar)
        }
        XCTAssertEqual(stats.bestDayStreak, 13)
        XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.habit))
        stats.addPlay(on: try date(2027, 1, 14), calendar: calendar)
        stats.addPlay(on: try date(2027, 1, 20), calendar: calendar)
        XCTAssertEqual(stats.bestDayStreak, 14)
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.habit))
        let copy = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(copy.bestDayStreak, 14)
    }

    func testMorePlaysMakeADayBrighter() {
        XCTAssertEqual([0, 1, 2, 3, 5, 6, 40].map { PlayCalendar.Day(number: 20_270_101, plays: $0).level }, [0, 1, 1, 2, 2, 3, 3])
        XCTAssertEqual(PlayCalendar.Day(number: 20_270_109, plays: 0).dayOfMonth, 9)
    }

    func testTheStatsKeepTheDaysAfterSaving() throws {
        let day = try date(2027, 1, 6)
        var stats = PlayerStats()
        stats.addPlay(on: day, calendar: calendar)
        let copy = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(copy.playCalendar(endingOn: day, calendar: calendar).activeDays, 1)
        let saved = #"{"plays":7,"clears":3,"fullCombos":1,"perfects":90,"bestCombo":40,"closeDodges":2,"seconds":300}"#
        let old = try JSONDecoder().decode(PlayerStats.self, from: Data(saved.utf8))
        XCTAssertEqual(old.playCalendar(endingOn: day, calendar: calendar).activeDays, 0)
    }

    func testMonthsAreCountedAcrossTheNewYear() throws {
        let january = try date(2027, 1, 6)
        XCTAssertNil(MonthlyPlays(plays: [202_701: 5], endingOn: january, calendar: calendar))
        let plays = [202_701: 5, 202_612: 9, 202_608: 2, 202_607: 40]
        let monthly = try XCTUnwrap(MonthlyPlays(plays: plays, endingOn: january, calendar: calendar))
        XCTAssertEqual(monthly.months.map(\.title), ["8월", "9월", "10월", "11월", "12월", "1월"])
        XCTAssertEqual(monthly.months.map(\.plays), [2, 0, 0, 0, 9, 5])
        XCTAssertEqual(monthly.text, "이번 달 5판 · 지난달 9판")
    }

    func testMonthsStartFromTheDaysAlreadySaved() throws {
        let january = try date(2027, 1, 6)
        let days = [20_261_230: 3, 20_261_231: 1, 20_270_102: 2]
        let started = MonthlyPlays.adding(january, to: nil, days: days, calendar: calendar)
        XCTAssertEqual(started, [202_612: 4, 202_701: 3])
        let next = MonthlyPlays.adding(january, to: started, days: days, calendar: calendar)
        XCTAssertEqual(next, [202_612: 4, 202_701: 4])
        var year = [202_512: 1]
        for month in 202_601...202_612 {
            year[month] = 1
        }
        let kept = MonthlyPlays.adding(january, to: year, days: [:], calendar: calendar)
        XCTAssertEqual(kept.count, MonthlyPlays.keptCount)
        XCTAssertNil(kept[202_512])
        XCTAssertEqual(kept[202_601], 1)
        var stats = PlayerStats()
        stats.addPlay(on: try date(2026, 12, 31), calendar: calendar)
        XCTAssertNil(stats.monthlyPlays(endingOn: january, calendar: calendar))
        stats.addPlay(on: january, calendar: calendar)
        XCTAssertEqual(stats.monthlyPlays(endingOn: january, calendar: calendar)?.text, "이번 달 1판 · 지난달 1판")
    }

    func testAFinishedGameCountsForItsDay() throws {
        let name = "play-calendar-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        let now = Date.now
        flow.start(autoPlays: true)
        flow.finish(cleared: true, on: now)
        XCTAssertEqual(flow.stats.playCalendar(endingOn: now).activeDays, 1)
    }
}

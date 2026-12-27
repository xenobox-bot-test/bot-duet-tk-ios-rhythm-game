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

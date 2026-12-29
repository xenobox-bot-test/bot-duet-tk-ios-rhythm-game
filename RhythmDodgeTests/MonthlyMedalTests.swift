import XCTest
@testable import RhythmDodge

@MainActor
final class MonthlyMedalTests: XCTestCase {
    private let calendar = DailyChallenge.calendar

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "medals-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }

    func testMedalsFollowTheNumberOfClearedDays() {
        XCTAssertEqual([0, 4, 5, 11, 12, 19, 20, 31].map(MonthlyMedal.earned), [
            nil, nil, .bronze, .bronze, .silver, .silver, .gold, .gold
        ])
        XCTAssertEqual(MonthlyRecord(month: 202612, clears: 3).progressText, "3일 깼어요. 동메달까지 2일")
        XCTAssertEqual(MonthlyRecord(month: 202612, clears: 12).progressText, "12일 깼어요. 금메달까지 8일")
        XCTAssertEqual(MonthlyRecord(month: 202612, clears: 20).progressText, "20일 깼어요. 가장 높은 메달이에요")
        XCTAssertEqual(MonthlyRecord(month: 202612, clears: 2).title, "2026년 12월")
        XCTAssertEqual(MonthlyRecord(month: 202612, clears: 2).resultText, "2일 · 메달 없음")
    }

    func testEachDayCountsOnceInItsOwnMonth() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            let first = try date(2026, 12, 30)
            XCTAssertEqual(store.months(endingOn: first), [MonthlyRecord(month: 202612, clears: 0)])
            store.recordClear(on: first)
            store.recordClear(on: first)
            store.recordClear(on: try date(2026, 12, 31))
            store.recordClear(on: try date(2027, 1, 1))
            XCTAssertEqual(
                store.months(endingOn: try date(2027, 1, 2)),
                [MonthlyRecord(month: 202701, clears: 1), MonthlyRecord(month: 202612, clears: 2)]
            )
        }
    }

    func testTheLastWeekIsCountedAfterAnUpdate() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            for day in 10...12 {
                store.recordClear(on: try date(2026, 12, day))
            }
            defaults.removeObject(forKey: "daily.months")
            store.recordClear(on: try date(2026, 12, 13))
            XCTAssertEqual(store.months(endingOn: try date(2026, 12, 13)), [MonthlyRecord(month: 202612, clears: 4)])
        }
    }

    func testOnlyTheLastTwelveMonthsAreKept() throws {
        try withDefaults { defaults in
            let store = DailyStreakStore(defaults: defaults)
            for month in 1...12 {
                store.recordClear(on: try date(2026, month, 15))
            }
            store.recordClear(on: try date(2027, 1, 15))
            let months = store.months(endingOn: try date(2027, 1, 20)).map(\.month)
            XCTAssertEqual(months.count, 12)
            XCTAssertEqual(months.first, 202701)
            XCTAssertEqual(months.last, 202602)
        }
    }
}

import XCTest
@testable import RhythmDodge

final class StreakKeeperTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    private func day(_ number: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 3, day: number, hour: 9)))
    }

    private func withStore(clearing days: ClosedRange<Int>, _ body: (DailyStreakStore) throws -> Void) throws {
        let name = "keeper-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = DailyStreakStore(defaults: defaults, calendar: calendar)
        for number in days {
            store.recordClear(on: try day(number))
        }
        try body(store)
    }

    func testAWeekInARowGivesAKeeper() throws {
        try withStore(clearing: 1...6) { store in
            XCTAssertEqual(store.keepers, 0)
            store.recordClear(on: try day(7))
            store.recordClear(on: try day(7))
            XCTAssertEqual(store.keepers, 1)
        }
        try withStore(clearing: 1...28) { store in
            XCTAssertEqual(store.streak(on: try day(28)), 28)
            XCTAssertEqual(store.keepers, DailyStreakStore.keeperLimit)
        }
    }

    func testAKeeperSavesOneMissedDay() throws {
        try withStore(clearing: 1...7) { store in
            XCTAssertFalse(store.isKept(on: try day(8)))
            XCTAssertTrue(store.isKept(on: try day(9)))
            XCTAssertEqual(store.streak(on: try day(9)), 7)
            store.recordClear(on: try day(9))
            XCTAssertEqual(store.streak(on: try day(9)), 8)
            XCTAssertEqual(store.keepers, 0)
            XCTAssertFalse(store.isKept(on: try day(9)))
            let week = store.recentDays(endingOn: try day(9)).map(\.isCleared)
            XCTAssertEqual(week, [true, true, true, true, true, false, true])
            XCTAssertEqual(store.streak(on: try day(11)), 0)
        }
    }

    func testTwoMissedDaysEndTheStreakAndKeepTheKeeper() throws {
        try withStore(clearing: 1...7) { store in
            XCTAssertEqual(store.streak(on: try day(10)), 0)
            store.recordClear(on: try day(10))
            XCTAssertEqual(store.streak(on: try day(10)), 1)
            XCTAssertEqual(store.keepers, 1)
        }
    }

    func testTheCardTellsAboutTheKeeper() throws {
        let challenge = DailyChallenge(date: try day(9), calendar: calendar)
        func text(keepers: Int, isKept: Bool) -> String? {
            DailyStatus(
                challenge: challenge,
                best: 0,
                isCleared: false,
                streak: 7,
                week: [],
                keepers: keepers,
                isKept: isKept
            ).keeperText
        }
        XCTAssertNil(text(keepers: 0, isKept: false))
        XCTAssertEqual(text(keepers: 2, isKept: false), "하루 빠져도 지킴이가 지켜 줘요 (2개)")
        XCTAssertEqual(text(keepers: 1, isKept: true), "지킴이가 연속 7일을 지켰어요. 오늘 깨면 이어져요")
    }
}

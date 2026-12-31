import XCTest
@testable import RhythmDodge

final class HolidayCountdownTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func text(_ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) throws -> String? {
        let parts = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        let date = try XCTUnwrap(calendar.date(from: parts))
        return HolidayCountdown(date: date, calendar: calendar)?.text
    }

    func testTheLastThreeDaysAreCounted() throws {
        XCTAssertNil(try text(5, 1))
        XCTAssertEqual(try text(5, 2), "어린이날까지 3일 남았어요")
        XCTAssertEqual(try text(5, 3), "어린이날까지 2일 남았어요")
        XCTAssertEqual(try text(5, 4, hour: 23, minute: 59), "내일은 어린이날이에요!")
        XCTAssertNil(try text(5, 5))
        XCTAssertNil(try text(5, 6))
    }

    func testChristmasIsCountedToTheDayItself() throws {
        XCTAssertNil(try text(12, 21))
        XCTAssertEqual(try text(12, 22), "크리스마스까지 3일 남았어요")
        XCTAssertEqual(try text(12, 23), "크리스마스까지 2일 남았어요")
        XCTAssertNil(try text(12, 24))
        XCTAssertNil(try text(12, 25))
    }

    func testTheNewYearIsCountedAcrossTheYear() throws {
        XCTAssertNil(try text(12, 28))
        XCTAssertEqual(try text(12, 29), "새해까지 3일 남았어요")
        XCTAssertEqual(try text(12, 30), "새해까지 2일 남았어요")
    }

    func testTheLastEveningCountsHoursAndMinutes() throws {
        XCTAssertNil(try text(12, 31, hour: 17, minute: 59))
        XCTAssertEqual(try text(12, 31, hour: 18), "새해까지 6시간 남았어요")
        XCTAssertEqual(try text(12, 31, hour: 20, minute: 33), "새해까지 3시간 27분 남았어요")
        XCTAssertEqual(try text(12, 31, hour: 23, minute: 59), "새해까지 1분 남았어요")
        XCTAssertNil(try text(1, 1, hour: 0))
    }
}

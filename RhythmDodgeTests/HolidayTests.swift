import XCTest
@testable import RhythmDodge

final class HolidayTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func holiday(_ year: Int, _ month: Int, _ day: Int) throws -> Holiday? {
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
        return Holiday(date: date, calendar: calendar)
    }

    func testHolidaysComeEveryYear() throws {
        for year in 2026...2028 {
            XCTAssertEqual(try holiday(year, 1, 1), .newYear)
            XCTAssertEqual(try holiday(year, 1, 3), .newYear)
            XCTAssertNil(try holiday(year, 1, 4))
            XCTAssertEqual(try holiday(year, 5, 5), .childrensDay)
            XCTAssertEqual(try holiday(year, 10, 9), .hangulDay)
            XCTAssertEqual(try holiday(year, 10, 31), .halloween)
            XCTAssertEqual(try holiday(year, 12, 24), .christmas)
            XCTAssertNil(try holiday(year, 12, 30))
            XCTAssertEqual(try holiday(year, 12, 31), .newYearsEve)
        }
    }

    func testEveryHolidayHasItsOwnWords() {
        XCTAssertEqual(Set(Holiday.allCases.map(\.greeting)).count, Holiday.allCases.count)
        XCTAssertEqual(Set(Holiday.allCases.map(\.clearText)).count, Holiday.allCases.count)
        XCTAssertEqual(Set(Holiday.allCases.map(\.icon)).count, Holiday.allCases.count)
    }

    func testAClearOnAHolidayIsCelebrated() {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        board.record(.miss)
        var cleared = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
        XCTAssertEqual(cleared.confettiCount, 0)
        XCTAssertNil(cleared.holidayText)
        cleared.holiday = .newYear
        XCTAssertEqual(cleared.confettiCount, Holiday.confettiCount)
        XCTAssertEqual(cleared.holidayText, Holiday.newYear.clearText)
        cleared.isSection = true
        XCTAssertNil(cleared.holidayText)
        XCTAssertEqual(cleared.confettiCount, 0)
        var failed = GameResult(song: Song.library[0], difficulty: .normal, cleared: false, board: board)
        failed.holiday = .newYear
        XCTAssertNil(failed.holidayText)
        XCTAssertEqual(failed.confettiCount, 0)
    }
}

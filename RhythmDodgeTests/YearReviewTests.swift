import XCTest
@testable import RhythmDodge

final class YearReviewTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: 15)))
    }

    private let plays = [202_512: 40, 202_603: 6, 202_608: 9, 202_612: 9, 202_701: 3]

    func testTheYearIsAddedUp() throws {
        let review = try XCTUnwrap(YearReview(plays: plays, on: date(2026, 12), calendar: calendar))
        XCTAssertEqual(review.year, 2026)
        XCTAssertEqual(review.title, "2026년 돌아보기")
        XCTAssertEqual(review.plays, 24)
        XCTAssertEqual(review.activeMonths, 3)
        XCTAssertEqual(review.busiest.number, 202_612)
        XCTAssertEqual(review.busiestText, "12월 9판")
        let text = review.shareText(favorite: Song.library[0])
        XCTAssertTrue(text.contains("24판"))
        XCTAssertTrue(text.contains(Song.library[0].title))
        XCTAssertFalse(review.shareText(favorite: nil).contains("곡은"))
    }

    func testJanuaryLooksBackAtTheLastYear() throws {
        let review = try XCTUnwrap(YearReview(plays: plays, on: date(2027, 1), calendar: calendar))
        XCTAssertEqual(review.year, 2026)
        XCTAssertEqual(review.plays, 24)
        XCTAssertNil(YearReview(plays: plays, on: try date(2027, 2), calendar: calendar))
    }

    func testAWholeYearIsStillThereInJanuary() throws {
        var months: [Int: Int]? = [:]
        for month in 1...12 {
            months = MonthlyPlays.adding(try date(2026, month), to: months, days: [:], calendar: calendar)
        }
        let kept = MonthlyPlays.adding(try date(2027, 1), to: months, days: [:], calendar: calendar)
        let review = try XCTUnwrap(YearReview(plays: kept, on: date(2027, 1), calendar: calendar))
        XCTAssertEqual(review.plays, 12)
        XCTAssertEqual(review.activeMonths, 12)
    }

    func testAFewPlaysAreNotReviewed() throws {
        XCTAssertNil(YearReview(plays: [202_605: YearReview.shownPlays - 1], on: try date(2026, 6), calendar: calendar))
    }
}

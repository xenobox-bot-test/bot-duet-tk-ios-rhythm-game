import UIKit
import XCTest
@testable import RhythmDodge

final class WidgetTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .gmt
        return calendar
    }

    private func moment(_ day: Int, hour: Int = 0) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour)))
    }

    func testTheGlanceMatchesTheChallengeOfThatDay() throws {
        for day in 1...14 {
            let morning = try moment(day, hour: 9)
            let challenge = DailyChallenge(date: morning, calendar: calendar)
            let glance = DailyGlance(date: morning, calendar: calendar)
            XCTAssertEqual(glance.difficulty, challenge.difficulty.title)
            XCTAssertEqual(glance.tempo, challenge.song.tempoText)
            XCTAssertEqual(glance.hue, challenge.song.hue)
            XCTAssertEqual(glance.rule, challenge.rule.title ?? "특별 규칙 없음")
            XCTAssertFalse(glance.detail.isEmpty)
            XCTAssertEqual(glance.icon, challenge.rule.icon)
        }
    }

    func testTheWeeklyGlanceShowsTheThreeSongsOfTheWeek() throws {
        let monday = try moment(4, hour: 9)
        let weekly = WeeklyCourse(date: monday, calendar: calendar)
        let glance = WeeklyGlance(date: monday, calendar: calendar)
        XCTAssertEqual(glance.songs, weekly.course.songs.map(\.title))
        XCTAssertEqual(glance.songs.count, 3)
        XCTAssertEqual(glance.length, weekly.course.lengthText)
        XCTAssertEqual(glance.deadline, "7일 남음")
        XCTAssertEqual(WeeklyGlance(date: try moment(10), calendar: calendar).deadline, "오늘까지")
    }

    func testEachRuleHasItsOwnPicture() {
        let icons = DailyRule.allCases.map(\.icon)
        XCTAssertEqual(Set(icons).count, icons.count)
        XCTAssertTrue(icons.allSatisfy { UIImage(systemName: $0) != nil })
    }

    func testTheWidgetsChangeAtMidnight() throws {
        let now = try moment(5, hour: 21)
        let midnights = try (6...11).map { try moment($0) }
        XCTAssertEqual(WidgetDays.dates(from: now, calendar: calendar), [now] + midnights)
    }

    @MainActor
    func testTappingAWidgetStartsWhatItShows() throws {
        for link in WidgetLink.allCases {
            XCTAssertEqual(WidgetLink(url: try XCTUnwrap(link.url)), link)
        }
        XCTAssertEqual(GameShortcut(link: .daily), .daily)
        XCTAssertEqual(GameShortcut(link: .weekly), .weeklyCourse)
        let flow = AppFlow()
        flow.open(.weeklyCourse)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("The weekly course did not start")
        }
        XCTAssertEqual(session.intro?.title, WeeklyCourse(date: .now).course.songs.first?.title)
    }

    func testOtherLinksDoNothing() throws {
        XCTAssertNil(WidgetLink(url: try XCTUnwrap(URL(string: "https://daily"))))
        XCTAssertNil(WidgetLink(url: try XCTUnwrap(URL(string: "rhythmdodge://shop"))))
    }
}

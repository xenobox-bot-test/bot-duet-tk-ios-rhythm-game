import XCTest
@testable import RhythmDodge

final class DailyGlanceTests: XCTestCase {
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
        }
    }

    func testTheWidgetChangesAtMidnight() throws {
        let now = try moment(5, hour: 21)
        let glances = DailyGlance.upcoming(from: now, calendar: calendar)
        let midnights = try (6...11).map { try moment($0) }
        XCTAssertEqual(glances.map(\.date), [now] + midnights)
    }

    @MainActor
    func testTappingTheWidgetStartsTheDailyChallenge() throws {
        let link = try XCTUnwrap(DailyGlance.link)
        let action = try XCTUnwrap(DailyGlance.action(for: link))
        let inbox = ShortcutInbox()
        XCTAssertTrue(QuickAction.ask(for: action, in: inbox))
        XCTAssertEqual(inbox.take(), .daily)
    }

    func testOtherLinksDoNothing() throws {
        let other = try XCTUnwrap(URL(string: "https://daily"))
        XCTAssertNil(DailyGlance.action(for: other))
    }
}

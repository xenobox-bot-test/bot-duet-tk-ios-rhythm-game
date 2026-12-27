import XCTest
@testable import RhythmDodge

@MainActor
final class WeeklyCourseTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func weekly(_ month: Int, _ day: Int, year: Int = 2027) throws -> WeeklyCourse {
        let parts = DateComponents(year: year, month: month, day: day, hour: 9)
        return WeeklyCourse(date: try XCTUnwrap(calendar.date(from: parts)), calendar: calendar)
    }

    func testTheCourseStaysTheSameFromMondayToSunday() throws {
        let monday = try weekly(12, 28, year: 2026)
        XCTAssertEqual(monday.course.id, "weekly-20261228")
        XCTAssertEqual(monday.daysLeft, 7)
        XCTAssertEqual(try weekly(1, 1).course, monday.course)
        let sunday = try weekly(1, 3)
        XCTAssertEqual(sunday.course, monday.course)
        XCTAssertEqual(sunday.deadlineText, "오늘까지")
        let next = try weekly(1, 4)
        XCTAssertEqual(next.course.id, "weekly-20270104")
        XCTAssertEqual(next.deadlineText, "7일 남음")
    }

    func testEveryWeekHasThreeDifferentSongsThatGetFaster() throws {
        var lineups: Set<[String]> = []
        for week in 0..<20 {
            let course = try weekly(1, 4 + 7 * week).course
            XCTAssertEqual(course.songs.count, 3)
            XCTAssertEqual(Set(course.songIDs).count, 3)
            XCTAssertEqual(course.songs.map(\.beatsPerMinute), course.songs.map(\.beatsPerMinute).sorted())
            lineups.insert(course.songIDs)
        }
        XCTAssertGreaterThan(lineups.count, 10)
    }

    func testStartingThisWeekForgetsOnlyOlderWeeks() throws {
        let name = "weekly-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let old = try weekly(1, 4).course
        let current = try weekly(1, 11).course
        for course in [old, current, Course.library[0]] {
            defaults.set(500, forKey: "course-best.\(course.id).normal")
        }
        let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
        flow.start(current)
        XCTAssertEqual(store.best(for: old, difficulty: .normal), 0)
        XCTAssertEqual(store.best(for: current, difficulty: .normal), 500)
        XCTAssertEqual(store.best(for: Course.library[0], difficulty: .normal), 500)
        flow.showSelection()
    }
}

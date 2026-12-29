import XCTest
@testable import RhythmDodge

@MainActor
private final class ReminderSpy: ReminderCenter {
    var allows = true
    private(set) var plans: [[Date]] = []

    func requestPermission() async -> Bool { allows }

    func replace(with dates: [Date]) {
        plans.append(dates)
    }
}

@MainActor
final class DailyReminderTests: XCTestCase {
    private let calendar = DailyChallenge.calendar

    private func date(_ day: Int, _ hour: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
    }

    private func withDefaults(_ body: @MainActor (UserDefaults) async throws -> Void) async throws {
        let name = "reminder-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try await body(defaults)
    }

    private func eventually(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertTrue(condition())
    }

    func testAWeekOfRemindersStartsWithTheNextOneAhead() throws {
        let morning = DailyReminder.dates(after: try date(10, 9), hour: 20, skipsToday: false)
        XCTAssertEqual(morning, try (10...16).map { try date($0, 20) })
        let night = DailyReminder.dates(after: try date(10, 21), hour: 20, skipsToday: false)
        XCTAssertEqual(night, try (11...17).map { try date($0, 20) })
        let cleared = DailyReminder.dates(after: try date(10, 9), hour: 20, skipsToday: true)
        XCTAssertEqual(cleared, try (11...17).map { try date($0, 20) })
    }

    func testTheReminderTellsTheRuleOfTheDay() throws {
        var rules: Set<DailyRule> = []
        for day in 1...28 {
            let noon = try date(day, 12)
            let rule = DailyChallenge(date: noon).rule
            let text = DailyReminder.text(for: noon)
            rules.insert(rule)
            XCTAssertEqual(text.contains("연속 기록"), rule == .plain)
            if let title = rule.title {
                XCTAssertTrue(text.contains(title))
            }
        }
        XCTAssertGreaterThan(rules.count, 1)
    }

    func testOpeningTheReminderStartsTheDailyChallenge() {
        let inbox = ShortcutInbox()
        ReminderTaps.open("something-else", in: inbox)
        XCTAssertNil(inbox.take())
        ReminderTaps.open("\(DailyReminder.identifierPrefix)3", in: inbox)
        XCTAssertEqual(inbox.take(), .daily)
    }

    func testTurningItOnPlansAndTurningItOffClears() async throws {
        try await withDefaults { defaults in
            let spy = ReminderSpy()
            let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults), reminders: spy)
            flow.refreshReminders()
            flow.settings.playsMusic = false
            XCTAssertTrue(spy.plans.isEmpty)
            flow.settings.remindsDaily = true
            await eventually { spy.plans.count == 1 }
            XCTAssertEqual(spy.plans.last?.count, DailyReminder.days)
            flow.settings.reminderHour = 9
            await eventually { spy.plans.count == 2 }
            XCTAssertEqual(spy.plans.last?.first.map { calendar.component(.hour, from: $0) }, 9)
            flow.settings.remindsDaily = false
            XCTAssertEqual(spy.plans.last, [])
            XCTAssertEqual(SettingsStore(defaults: defaults).load().reminderHour, 9)
        }
    }

    func testARefusalTurnsTheSettingBackOff() async throws {
        try await withDefaults { defaults in
            let spy = ReminderSpy()
            spy.allows = false
            let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults), reminders: spy)
            flow.settings.remindsDaily = true
            await eventually { flow.isReminderDenied }
            XCTAssertFalse(flow.settings.remindsDaily)
            XCTAssertEqual(spy.plans, [[]])
        }
    }

    func testClearingTheDailySkipsToday() async throws {
        try await withDefaults { defaults in
            var settings = GameSettings()
            settings.remindsDaily = true
            settings.reminderHour = 23
            let store = SettingsStore(defaults: defaults)
            store.save(settings)
            let spy = ReminderSpy()
            let flow = AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: store,
                reminders: spy
            )
            let noon = try date(10, 12)
            flow.refreshReminders(now: noon)
            XCTAssertEqual(spy.plans.last?.first, try date(10, 23))
            flow.startDaily(on: noon, autoPlays: true)
            flow.finish(cleared: true)
            flow.refreshReminders(now: noon)
            XCTAssertEqual(spy.plans.last?.first, try date(11, 23))
            flow.showSelection()
        }
    }
}

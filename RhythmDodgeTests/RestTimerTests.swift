import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class RestTimerTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func at(_ minutes: Double) -> Date {
        start.addingTimeInterval(minutes * 60)
    }

    func testTheReminderComesOnceEveryThirtyMinutes() {
        var timer = RestTimer()
        let reminders = (1...35).map { game in
            timer.add(seconds: 120, endingAt: at(Double(game) * 2))
        }
        XCTAssertEqual(reminders.compactMap { $0 }, [30, 60])
        XCTAssertEqual(reminders.firstIndex(of: 30), 14)
        XCTAssertEqual(reminders.firstIndex(of: 60), 29)
    }

    func testALongBreakStartsOver() {
        var timer = RestTimer()
        XCTAssertNil(timer.add(seconds: 29 * 60, endingAt: at(29)))
        XCTAssertNil(timer.add(seconds: 120, endingAt: at(41)))
        XCTAssertNil(timer.add(seconds: 27 * 60, endingAt: at(68)))
        XCTAssertEqual(timer.add(seconds: 120, endingAt: at(70)), 30)
    }

    func testAShortPauseDoesNotStartOver() {
        var timer = RestTimer()
        XCTAssertNil(timer.add(seconds: 29 * 60, endingAt: at(29)))
        XCTAssertEqual(timer.add(seconds: 120, endingAt: at(40)), 30)
    }

    func testTheResultCarriesTheReminder() throws {
        let name = "rest-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        var reminded: [Int] = []
        var played = 0.0
        while played < RestTimer.interval + 120 {
            flow.start()
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            played += session.time
            flow.finish(cleared: false, on: start.addingTimeInterval(played))
            guard case .result(let result) = flow.screen else {
                throw UnexpectedScreen()
            }
            if let minutes = result.restMinutes {
                XCTAssertGreaterThanOrEqual(played, RestTimer.interval)
                reminded.append(minutes)
            }
            flow.showSelection()
        }
        XCTAssertEqual(reminded, [30])
        XCTAssertEqual(RestTimer.text(minutes: 30), "쉬지 않고 30분 넘게 했어요. 눈과 손을 잠깐 쉬어 주세요")
    }
}

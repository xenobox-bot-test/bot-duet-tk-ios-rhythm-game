import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class PastDailyTests: XCTestCase {
    private let today = Date(timeIntervalSince1970: 1_790_000_000)

    private func day(_ offset: Int) throws -> Date {
        try XCTUnwrap(DailyChallenge.calendar.date(byAdding: .day, value: offset, to: today))
    }

    private func withFlow(_ body: (AppFlow, DailyStreakStore, HighScoreStore) throws -> Void) throws {
        let name = "past-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let streaks = DailyStreakStore(defaults: defaults)
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                streaks: streaks,
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            ),
            streaks,
            store
        )
    }

    private func finish(_ flow: AppFlow) throws -> GameResult {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true, on: today)
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    func testTheLastSixDaysAreListedFromTheNewest() throws {
        try withFlow { flow, streaks, _ in
            try [-3, -2].forEach { streaks.recordClear(on: try day($0)) }
            let past = flow.pastDailies(on: today)
            let expected = try (1...6).map { DailyChallenge(date: try day(-$0)).day }
            XCTAssertEqual(past.map(\.id), expected)
            XCTAssertEqual(past.map(\.isCleared), [false, true, true, false, false, false])
            XCTAssertFalse(past.contains { $0.id == DailyChallenge(date: today).day })
        }
    }

    func testAPastDayKeepsItsNotesAndRules() throws {
        try withFlow { flow, _, _ in
            let past = flow.pastDailies(on: today)[0]
            let parts = DailyChallenge.calendar.dateComponents([.month, .day], from: past.date)
            let month = try XCTUnwrap(parts.month)
            let dayOfMonth = try XCTUnwrap(parts.day)
            XCTAssertEqual(past.title, "\(month)월 \(dayOfMonth)일의 도전")
            XCTAssertEqual(past.song.id, past.challenge.song.id)
            XCTAssertEqual(
                Chart(song: past.song, difficulty: past.challenge.difficulty),
                Chart(song: past.challenge.song, difficulty: past.challenge.difficulty)
            )
            flow.start(past, autoPlays: true)
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertEqual(session.intro?.title, past.title)
            XCTAssertEqual(session.rules, past.challenge.rule.rules)
        }
    }

    func testClearingAPastDayDoesNotTouchTheStreak() throws {
        try withFlow { flow, streaks, store in
            flow.startDaily(on: today, autoPlays: true)
            let daily = try finish(flow)
            XCTAssertEqual(streaks.streak(on: today), 1)
            let marks = streaks.recentDays(endingOn: today)

            let past = flow.pastDailies(on: today)[1]
            flow.start(past, autoPlays: true)
            let result = try finish(flow)
            XCTAssertTrue(result.cleared)
            XCTAssertTrue(result.isNewRecord)
            XCTAssertEqual(streaks.streak(on: today), 1)
            XCTAssertTrue(streaks.isCleared(on: today))
            XCTAssertEqual(streaks.recentDays(endingOn: today), marks)
            XCTAssertEqual(store.best(for: daily.song, difficulty: daily.difficulty), daily.board.score)
        }
    }
}

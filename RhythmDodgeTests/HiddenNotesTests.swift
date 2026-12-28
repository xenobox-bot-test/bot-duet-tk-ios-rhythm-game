import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class HiddenNotesTests: XCTestCase {
    private func withFlow(_ check: (AppFlow) throws -> Void) throws {
        let name = "hidden-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try check(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            )
        )
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    func testNotesHideOnlyWhenTurnedOn() throws {
        try withFlow { flow in
            flow.start()
            XCTAssertFalse(try game(in: flow).rules.hidesNotes)
            flow.settings.hidesNotes = true
            flow.restart()
            XCTAssertTrue(try game(in: flow).rules.hidesNotes)
            flow.startEndless()
            XCTAssertTrue(try game(in: flow).rules.hidesNotes)
        }
    }

    func testTheDailyChallengeKeepsItsOwnRules() throws {
        try withFlow { flow in
            flow.settings.hidesNotes = true
            for offset in 0..<8 {
                let date = Date(timeIntervalSince1970: 1_800_000_000 + Double(offset) * 86_400)
                flow.startDaily(on: date)
                XCTAssertEqual(try game(in: flow).rules, DailyChallenge(date: date).rule.rules)
            }
        }
    }

    func testAHiddenSongIsStillRecorded() throws {
        try withFlow { flow in
            flow.settings.hidesNotes = true
            flow.difficulty = .easy
            flow.start(autoPlays: true)
            let session = try game(in: flow)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            XCTAssertEqual(flow.best(for: flow.song), session.board.score)
            XCTAssertGreaterThan(session.board.score, 0)
        }
    }

    func testNotesAreGoneBeforeTheLine() {
        let rules = GameRules(hidesNotes: true)
        XCTAssertEqual(rules.noteOpacity(at: 0.2), 1)
        XCTAssertEqual(rules.noteOpacity(at: 0.8), 0)
        XCTAssertEqual(GameRules().noteOpacity(at: 0.8), 1)
    }

    func testTheSettingIsSaved() throws {
        var settings = GameSettings()
        XCTAssertFalse(settings.hidesNotes)
        settings.hidesNotes = true
        settings.shufflesNotes = true
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class EndsOnMistakeTests: XCTestCase {
    private let rules = GameRules(endsOnMistake: true)

    private func engine(_ notes: [Note], neverFails: Bool = false) -> GameEngine {
        GameEngine(
            chart: Chart(notes: notes, approachTime: 1, duration: 10),
            neverFails: neverFails,
            rules: rules
        )
    }

    func testAMissEndsTheSong() {
        var game = engine([
            Note(id: 0, kind: .beat, lane: .left, time: 1, hold: 0),
            Note(id: 1, kind: .beat, lane: .right, time: 3, hold: 0)
        ])
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.phase, .playing)
        XCTAssertEqual(game.advance(to: 5).last, .finished(cleared: false))
        XCTAssertEqual(game.phase, .failed)
        XCTAssertEqual(game.board.mistakes, 1)
        XCTAssertLessThan(game.time, 4)
    }

    func testAnObstacleOrABrokenHoldEndsTheSong() {
        var hit = engine([Note(id: 0, kind: .obstacle, lane: .center, time: 1, hold: 0)])
        _ = hit.tap(.center, at: 0.2)
        _ = hit.advance(to: 2)
        XCTAssertEqual(hit.phase, .failed)
        var hold = engine([Note(id: 0, kind: .beat, lane: .left, time: 1, hold: 2)])
        _ = hold.tap(.left, at: 1)
        XCTAssertEqual(hold.release(.left, at: 1.5).last, .finished(cleared: false))
        XCTAssertEqual(hold.phase, .failed)
        XCTAssertEqual(hold.advance(to: 9), [])
    }

    func testAShieldStillSavesTheGame() {
        var game = engine([
            Note(id: 0, kind: .shield, lane: .left, time: 1, hold: 0),
            Note(id: 1, kind: .obstacle, lane: .left, time: 2, hold: 0)
        ])
        _ = game.tap(.left, at: 1)
        _ = game.advance(to: 11)
        XCTAssertEqual(game.phase, .cleared)
        XCTAssertEqual(game.board.mistakes, 0)
    }

    func testNeverFailingWins() {
        var game = engine([Note(id: 0, kind: .beat, lane: .left, time: 1, hold: 0)], neverFails: true)
        _ = game.advance(to: 11)
        XCTAssertEqual(game.phase, .cleared)
    }

    func testAMistakeCanStartTheSongAgainAtOnce() throws {
        let name = "retry-at-once-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.settings.endsOnMistake = true
        flow.settings.retriesAtOnce = true
        flow.start()
        guard case .playing(let first) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = first.frame(at: 0)
        _ = first.frame(at: 20)
        XCTAssertEqual(first.phase, .failed)
        flow.finish(cleared: false)
        guard case .playing(let second) = flow.screen else {
            return XCTFail("expected another try")
        }
        XCTAssertFalse(second === first)
        XCTAssertEqual(second.intro?.detail, "2번째 도전 · 한 번 틀리면 끝!")
        XCTAssertEqual(flow.stats.plays, 1)
        flow.settings.retriesAtOnce = false
        _ = second.frame(at: 0)
        _ = second.frame(at: 20)
        flow.finish(cleared: false)
        guard case .result = flow.screen else {
            return XCTFail("expected a result")
        }
        flow.restart()
        guard case .playing(let third) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(third.intro?.detail, "한 번 틀리면 끝! 풀콤보에 도전해요")
    }

    func testRetryingAtOnceNeedsTheOneMistakeChallenge() throws {
        let name = "retry-needs-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.settings.retriesAtOnce = true
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: 30)
        flow.finish(cleared: false)
        guard case .result = flow.screen else {
            return XCTFail("expected a result")
        }
    }

    func testTheSettingReachesTheGameAndTheResultIsKept() throws {
        let name = "ends-on-mistake-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.settings.endsOnMistake = true
        XCTAssertTrue(SettingsStore(defaults: defaults).load().endsOnMistake)
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertTrue(session.rules.endsOnMistake)
        XCTAssertEqual(session.intro?.detail, "한 번 틀리면 끝! 풀콤보에 도전해요")
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        XCTAssertEqual(session.phase, .cleared)
        flow.finish(cleared: true)
        guard case .result(let result) = flow.screen else {
            return XCTFail("expected a result")
        }
        XCTAssertFalse(result.isUnranked)
        XCTAssertGreaterThan(store.best(for: result.song, difficulty: result.difficulty), 0)
        flow.settings.neverFails = true
        flow.start()
        guard case .playing(let practice) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertFalse(practice.rules.endsOnMistake)
    }
}

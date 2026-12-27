import XCTest
@testable import RhythmDodge

@MainActor
final class ReplayTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "replay-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(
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

    private func result(in flow: AppFlow) throws -> GameResult {
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    private func playByHand(_ session: GameSession, seed: UInt64) {
        var generator = SeededGenerator(seed: seed)
        let moves = AutoPlayer(chart: session.chart).moves
        let holds = session.chart.notes.filter { $0.hold > 0 }
        var touches = moves.map { (time: $0.time + Double.random(in: -0.09...0.11, using: &generator), lane: $0.lane, isTap: true) }
        touches += holds.map { (time: $0.endTime + Double.random(in: -0.3...0.1, using: &generator), lane: $0.lane, isTap: false) }
        touches.sort { $0.time < $1.time }
        var next = 0
        var now = 0.0
        while session.phase == .playing, now < session.chart.duration + 1 {
            _ = session.frame(at: now)
            now += Double.random(in: 0.008...0.05, using: &generator)
            while next < touches.count, touches[next].time <= now {
                let touch = touches[next]
                _ = touch.isTap ? session.tap(touch.lane, at: touch.time) : session.release(touch.lane, at: touch.time)
                next += 1
            }
        }
    }

    private func watch(_ session: GameSession, step: TimeInterval) {
        var now = 0.0
        while session.phase == .playing, now < session.chart.duration + 1 {
            _ = session.frame(at: now)
            now += step
        }
    }

    func testAReplayEndsWithTheSameBoardAtAnyFrameRate() throws {
        for seed in [1, 2, 3, 4] as [UInt64] {
            let chart = Chart(song: Song.library[Int(seed)], difficulty: .hard)
            let session = GameSession(chart: chart, inputOffset: 0.02, neverFails: seed.isMultiple(of: 2))
            playByHand(session, seed: seed)
            XCTAssertNotEqual(session.phase, .playing)
            XCTAssertGreaterThan(session.board.score, 0)
            for step in [1.0 / 120, 1.0 / 24] {
                let replay = try XCTUnwrap(
                    session.makeReplay(intro: GameSession.Intro(title: "곡", detail: "다시"), feedback: nil)
                )
                watch(replay, step: step)
                XCTAssertEqual(replay.phase, session.phase)
                XCTAssertEqual(replay.board, session.board)
            }
        }
    }

    func testTouchesDoNotChangeAReplay() throws {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let session = GameSession(chart: chart)
        playByHand(session, seed: 9)
        let replay = try XCTUnwrap(
            session.makeReplay(intro: GameSession.Intro(title: "곡", detail: "다시"), feedback: nil)
        )
        _ = replay.frame(at: 0)
        XCTAssertEqual(replay.tap(.left, at: 0.5), [])
        XCTAssertTrue(replay.inputs.isEmpty)
        XCTAssertNil(GameSession(chart: chart).makeReplay(intro: GameSession.Intro(title: "", detail: ""), feedback: nil))
    }

    func testWatchingReturnsToTheSameResultWithoutRecordingAgain() throws {
        try withFlow { flow in
            flow.start()
            let session = try game(in: flow)
            playByHand(session, seed: 3)
            flow.finish(cleared: session.phase == .cleared)
            let finished = try result(in: flow)
            let stats = flow.stats
            XCTAssertTrue(flow.canReplay)
            flow.watchReplay()
            let replay = try game(in: flow)
            XCTAssertEqual(replay.watching, .replay)
            flow.restart()
            XCTAssertEqual(try game(in: flow).watching, .replay)
            flow.finish(cleared: true)
            XCTAssertEqual(try result(in: flow), finished)
            XCTAssertEqual(flow.stats, stats)
            XCTAssertTrue(flow.canReplay)
            flow.restart()
            XCTAssertNil(try game(in: flow).watching)
            XCTAssertFalse(flow.canReplay)
        }
    }

    func testAutomaticGamesHaveNothingToReplay() throws {
        try withFlow { flow in
            flow.start(autoPlays: true)
            let session = try game(in: flow)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            XCTAssertFalse(flow.canReplay)
            flow.watchReplay()
            XCTAssertTrue(try result(in: flow).cleared)
        }
    }
}

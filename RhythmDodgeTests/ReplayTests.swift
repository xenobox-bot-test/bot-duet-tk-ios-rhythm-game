import XCTest
@testable import RhythmDodge

private extension ScoreBoard {
    func judgedCount(before time: TimeInterval) -> Int {
        timeline.filter { $0.time < time - 0.2 }.count
    }
}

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

    private func playByHand(_ session: GameSession, seed: UInt64, missingEvery skipped: Int = .max) {
        var generator = SeededGenerator(seed: seed)
        let moves = AutoPlayer(chart: session.chart).moves.enumerated().filter { ($0.offset + 1) % skipped != 0 }.map(\.element)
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

    func testSkippingToAMistakeLandsJustBeforeIt() throws {
        let chart = Chart(song: Song.library[2], difficulty: .hard)
        let session = GameSession(chart: chart, neverFails: true)
        playByHand(session, seed: 5, missingEvery: 9)
        XCTAssertGreaterThan(session.mistakes.count, 3)
        XCTAssertNil(session.nextMistakeStart)
        var replay = try XCTUnwrap(session.makeReplay(intro: nil, feedback: nil))
        var starts: [TimeInterval] = []
        while let start = replay.nextMistakeStart {
            starts.append(start)
            replay = try XCTUnwrap(session.makeReplay(from: start, intro: nil, feedback: nil))
            _ = replay.frame(at: 100)
            XCTAssertEqual(replay.time, start, accuracy: 0.001)
            XCTAssertEqual(replay.board.judgedCount(before: start), session.board.judgedCount(before: start))
        }
        XCTAssertEqual(starts, starts.sorted())
        XCTAssertGreaterThan(starts.count, 1)
        XCTAssertTrue(starts.allSatisfy { start in
            session.mistakes.contains { abs($0 - GameSession.mistakeLead - start) < 0.001 }
        })
        var now = 100.0
        while replay.phase == .playing, now < 100 + chart.duration + 1 {
            now += 1.0 / 60
            _ = replay.frame(at: now)
        }
        XCTAssertEqual(replay.board, session.board)
    }

    func testTheSkipButtonStaysInTheReplay() throws {
        try withFlow { flow in
            flow.settings.neverFails = true
            flow.start()
            let session = try game(in: flow)
            _ = session.frame(at: 0)
            _ = session.tap(.left, at: 0.1)
            var now = 0.0
            while session.phase == .playing, now < session.chart.duration + 1 {
                now += 1.0 / 60
                _ = session.frame(at: now)
            }
            flow.finish(cleared: true)
            let finished = try result(in: flow)
            flow.skipToNextMistake()
            XCTAssertEqual(try result(in: flow), finished)
            flow.watchReplay()
            let whole = try game(in: flow)
            flow.skipToNextMistake()
            let skipped = try game(in: flow)
            XCTAssertFalse(whole === skipped)
            XCTAssertGreaterThan(skipped.startTime, 0)
            XCTAssertEqual(skipped.watching, .replay)
            flow.leaveGame()
            XCTAssertEqual(try result(in: flow), finished)
        }
    }

    func testASlowReplayEndsWithTheSameBoard() throws {
        let chart = Chart(song: Song.library[1], difficulty: .hard)
        let session = GameSession(chart: chart, neverFails: true)
        playByHand(session, seed: 6)
        let replay = try XCTUnwrap(session.makeReplay(rate: GameSession.slowViewRate, intro: nil, feedback: nil))
        var now = 0.0
        while replay.phase == .playing, now < chart.duration * 2 + 2 {
            _ = replay.frame(at: now)
            now += 1.0 / 60
        }
        XCTAssertGreaterThan(now, chart.duration * 2 - 0.5)
        XCTAssertEqual(replay.board, session.board)
    }

    func testTheSpeedChangesWhereTheReplayIsAndStaysForTheNextMistake() throws {
        try withFlow { flow in
            flow.settings.neverFails = true
            flow.start()
            let played = try game(in: flow)
            playByHand(played, seed: 4, missingEvery: 9)
            flow.finish(cleared: true)
            let finished = try result(in: flow)
            flow.toggleSlowView()
            XCTAssertEqual(try result(in: flow), finished)

            flow.watchReplay()
            let whole = try game(in: flow)
            XCTAssertEqual(whole.viewRate, 1)
            _ = whole.frame(at: 0)
            _ = whole.frame(at: 1)
            flow.toggleSlowView()
            let slow = try game(in: flow)
            XCTAssertEqual(slow.viewRate, 0.5)
            XCTAssertEqual(slow.time, 1, accuracy: 0.001)
            flow.skipToNextMistake()
            let skipped = try game(in: flow)
            XCTAssertFalse(skipped === slow)
            XCTAssertEqual(skipped.viewRate, 0.5)
            flow.toggleSlowView()
            XCTAssertEqual(try game(in: flow).viewRate, 1)
            flow.leaveGame()
            XCTAssertEqual(try result(in: flow), finished)
        }
    }

    func testSteppingBackAfterSkippingToAMistake() throws {
        try withFlow { flow in
            flow.settings.neverFails = true
            flow.start()
            let played = try game(in: flow)
            playByHand(played, seed: 4, missingEvery: 9)
            flow.finish(cleared: true)
            let finished = try result(in: flow)
            flow.watchReplay()
            while try game(in: flow).nextMistakeStart != nil {
                flow.skipToNextMistake()
            }
            let last = try game(in: flow).startTime
            XCTAssertGreaterThan(last, GameSession.stepBackSeconds)
            flow.stepBack()
            let back = try game(in: flow)
            XCTAssertEqual(back.startTime, last - GameSession.stepBackSeconds, accuracy: 0.001)
            XCTAssertNotNil(back.nextMistakeStart)
            var now = 0.0
            while back.phase == .playing, now < back.chart.duration + 1 {
                _ = back.frame(at: now)
                now += 1.0 / 60
            }
            XCTAssertEqual(back.board, played.board)
            flow.leaveGame()
            XCTAssertEqual(try result(in: flow), finished)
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

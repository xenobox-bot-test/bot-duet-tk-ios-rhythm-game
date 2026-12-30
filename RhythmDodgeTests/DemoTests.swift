import XCTest
@testable import RhythmDodge

@MainActor
final class DemoTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "demo-\(UUID().uuidString)"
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

    private func session(of flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            XCTFail("\(flow.screen)")
            throw CancellationError()
        }
        return session
    }

    func testTheDemoPlaysTheChosenSongByItself() throws {
        try withFlow { flow in
            flow.select(Song.library[1])
            flow.difficulty = .hard
            flow.watchDemo()
            let session = try self.session(of: flow)
            XCTAssertTrue(session.isDemo)
            XCTAssertTrue(session.intro?.detail.contains("어려움 시범") ?? false)
            XCTAssertEqual(session.chart, Chart(song: Song.library[1], difficulty: .hard))
            _ = session.frame(at: 0)
            _ = session.tap(.left, at: 0.1)
            _ = session.frame(at: session.chart.duration)
            XCTAssertEqual(session.board.count(of: .miss), 0)
            XCTAssertGreaterThan(session.board.score, 0)
        }
    }

    func testNothingIsRecordedAfterADemo() throws {
        try withFlow { flow in
            flow.watchDemo()
            let session = try self.session(of: flow)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            guard case .select = flow.screen else {
                return XCTFail("\(flow.screen)")
            }
            XCTAssertEqual(flow.stats, PlayerStats())
            XCTAssertEqual(flow.best(for: flow.song), 0)
            XCTAssertNil(flow.bestRank(for: flow.song))
            XCTAssertTrue(flow.isNewcomer)
        }
    }

    func testADemoCanSlowDownAndSpeedUpWhereItIs() throws {
        try withFlow { flow in
            flow.difficulty = .hard
            flow.start()
            let played = try self.session(of: flow)
            flow.toggleSlowView()
            XCTAssertTrue(try self.session(of: flow) === played)

            flow.watchDemo()
            let demo = try self.session(of: flow)
            let middle = demo.chart.duration / 2
            _ = demo.frame(at: 0)
            _ = demo.frame(at: middle)
            flow.toggleSlowView()
            let slow = try self.session(of: flow)
            XCTAssertTrue(slow.isDemo)
            XCTAssertEqual(slow.viewRate, 0.5)
            XCTAssertEqual(slow.time, middle, accuracy: 0.001)
            XCTAssertEqual(slow.board.score, demo.board.score)
            _ = slow.frame(at: 10)
            _ = slow.frame(at: 12)
            XCTAssertEqual(slow.time, middle + 1, accuracy: 0.001)
            flow.toggleSlowView()
            let fast = try self.session(of: flow)
            XCTAssertEqual(fast.viewRate, 1)
            _ = fast.frame(at: 20)
            _ = fast.frame(at: 20 + fast.chart.duration)
            XCTAssertEqual(fast.phase, .cleared)
            XCTAssertEqual(fast.board.count(of: .miss), 0)
            XCTAssertEqual(fast.board.obstacleHits, 0)
        }
    }

    func testSteppingBackKeepsTheSpeedAndStopsAtTheStart() throws {
        try withFlow { flow in
            flow.start()
            let played = try self.session(of: flow)
            flow.stepBack()
            XCTAssertTrue(try self.session(of: flow) === played)

            flow.watchDemo()
            let demo = try self.session(of: flow)
            _ = demo.frame(at: 0)
            _ = demo.frame(at: 12)
            flow.toggleSlowView()
            flow.stepBack()
            let back = try self.session(of: flow)
            XCTAssertEqual(back.time, 7, accuracy: 0.001)
            XCTAssertEqual(back.viewRate, 0.5)
            XCTAssertLessThan(back.board.score, demo.board.score)
            flow.stepBack()
            flow.stepBack()
            let first = try self.session(of: flow)
            XCTAssertEqual(first.time, 0)
            XCTAssertEqual(first.board, ScoreBoard())
            _ = first.frame(at: 0)
            _ = first.frame(at: first.chart.duration * 2)
            XCTAssertEqual(first.phase, .cleared)
            XCTAssertEqual(first.board.count(of: .miss), 0)
        }
    }

    func testThePlayerCanTakeOverOrWatchAgain() throws {
        try withFlow { flow in
            flow.watchDemo()
            flow.restart()
            XCTAssertTrue(try self.session(of: flow).isDemo)
            flow.start()
            XCTAssertFalse(try self.session(of: flow).isDemo)
            flow.restart()
            XCTAssertFalse(try self.session(of: flow).isDemo)
        }
    }
}

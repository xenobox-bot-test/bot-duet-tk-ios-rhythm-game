import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class ProgressMarkTests: XCTestCase {
    private let chart = Chart(
        notes: [1.0, 2, 3].enumerated().map { Note(id: $0.offset, kind: .beat, lane: .left, time: $0.element) },
        approachTime: 1,
        duration: 4
    )

    private func finished() -> GameSession {
        let session = GameSession(chart: chart)
        for step in 0...160 {
            _ = session.frame(at: Double(step) / 40)
            if step == 40 {
                _ = session.tap(.left, at: 1)
            }
        }
        return session
    }

    func testEachMistakeLeavesAMarkWhereItHappened() {
        let session = finished()
        XCTAssertEqual(session.mistakeMarks.count, 2)
        for (mark, time) in zip(session.mistakeMarks, [2.0, 3]) {
            XCTAssertGreaterThanOrEqual(mark, time / 4)
            XCTAssertLessThan(mark, (time + 0.3) / 4)
        }
        XCTAssertTrue(GameSession(chart: chart).mistakeMarks.isEmpty)
    }

    func testAReplayShowsEveryMistakeFromTheStart() throws {
        let session = finished()
        let replay = try XCTUnwrap(session.makeReplay(intro: nil, feedback: nil))
        XCTAssertEqual(replay.mistakeMarks, session.mistakeMarks)
    }

    func testTheFlagStandsWhereTheSongWasLostUntilItIsCleared() throws {
        let name = "marks-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        func session() throws -> GameSession {
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            return session
        }

        flow.difficulty = .hard
        flow.start()
        let first = try session()
        XCTAssertNil(first.reachedBefore)
        var now = 0.0
        while first.phase == .playing, now < first.chart.duration + 1 {
            _ = first.frame(at: now)
            now += 1.0 / 30
        }
        XCTAssertEqual(first.phase, .failed)
        flow.finish(cleared: false)
        let percent = try XCTUnwrap(store.farthestPercent(for: flow.song, difficulty: .hard))

        flow.restart()
        let second = try session()
        XCTAssertEqual(try XCTUnwrap(second.reachedBefore), Double(percent) / 100, accuracy: 0.0001)
        _ = second.frame(at: 0)
        for move in AutoPlayer(chart: second.chart).moves {
            _ = second.frame(at: move.time)
            _ = second.tap(move.lane, at: move.time)
        }
        _ = second.frame(at: second.chart.duration)
        XCTAssertEqual(second.phase, .cleared)
        flow.finish(cleared: true)

        flow.restart()
        XCTAssertNil(try session().reachedBefore)
    }
}

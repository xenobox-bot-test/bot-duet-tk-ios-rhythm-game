import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class LaneFocusTests: XCTestCase {
    func testMostNotesMoveToTheChosenLaneAndCanStillBePlayed() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                for lane in Lane.allCases {
                    let name = "\(song.id)-\(difficulty.rawValue)-\(lane.title)"
                    let focused = chart.focused(on: lane)
                    let hits = focused.notes.filter(\.kind.isHittable)
                    XCTAssertEqual(hits.map(\.time), chart.notes.filter(\.kind.isHittable).map(\.time), name)
                    let share = Double(hits.filter { $0.lane == lane }.count) / Double(hits.count)
                    XCTAssertGreaterThan(share, 0.5, name)
                    XCTAssertLessThan(share, 0.7, name)
                    XCTAssertEqual(focused.notes.map(\.id), Array(focused.notes.indices), name)
                    XCTAssertEqual(focused, chart.focused(on: lane), name)
                    var engine = GameEngine(chart: focused)
                    for move in AutoPlayer(chart: focused).moves {
                        _ = engine.tap(move.lane, at: move.time)
                    }
                    _ = engine.advance(to: focused.duration)
                    XCTAssertEqual(engine.phase, .cleared, name)
                    XCTAssertEqual(engine.board.mistakes, 0, name)
                }
            }
        }
    }

    func testTheLaneIsOfferedOnlyWhenOneLaneIsWeak() {
        var board = ScoreBoard()
        (0..<4).forEach { board.record(.miss, at: Double($0), in: .left) }
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: board)
        XCTAssertEqual(result.practiceLane, .left)
        result.isSection = true
        XCTAssertNil(result.practiceLane)
        result.isSection = false
        result.survivedSeconds = 40
        XCTAssertNil(result.practiceLane)
        let clean = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard())
        XCTAssertNil(clean.practiceLane)
    }

    func testPracticeIsNotRecordedAndLeadsBackToTheSong() throws {
        let name = "focus-\(UUID().uuidString)"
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
        func result() throws -> GameResult {
            guard case .result(let result) = flow.screen else {
                throw UnexpectedScreen()
            }
            return result
        }

        flow.difficulty = .easy
        flow.start()
        let first = try session()
        _ = first.frame(at: 0)
        for move in AutoPlayer(chart: first.chart).moves {
            _ = first.frame(at: move.time)
            let isMissed = move.lane == .left && first.chart.notes.contains {
                $0.kind.isHittable && $0.time == move.time
            }
            if !isMissed {
                _ = first.tap(move.lane, at: move.time)
            }
        }
        _ = first.frame(at: first.chart.duration)
        flow.finish(cleared: first.phase == .cleared)
        let lane = try XCTUnwrap(try result().practiceLane)
        XCTAssertEqual(lane, .left)
        let best = store.best(for: Song.library[0], difficulty: .easy)
        let plays = flow.stats.plays

        flow.practiceWeakLane()
        let practice = try session()
        XCTAssertTrue(practice.neverFails)
        XCTAssertEqual(practice.chart, first.chart.focused(on: .left))
        XCTAssertTrue(practice.intro?.detail.hasPrefix("왼쪽 레인 연습") == true)
        _ = practice.frame(at: 0)
        _ = practice.frame(at: practice.chart.duration)
        flow.finish(cleared: true)
        XCTAssertTrue(try result().isSection)
        XCTAssertEqual(store.best(for: Song.library[0], difficulty: .easy), best)
        XCTAssertEqual(flow.stats.plays, plays)

        flow.startSection(at: Chart.slowRate)
        XCTAssertEqual(try session().chart, first.chart.focused(on: .left).played(at: Chart.slowRate))
        _ = try session().frame(at: 0)
        _ = try session().frame(at: try session().chart.duration)
        flow.finish(cleared: true)
        flow.startWholeSong()
        XCTAssertEqual(try session().chart, first.chart)
    }
}

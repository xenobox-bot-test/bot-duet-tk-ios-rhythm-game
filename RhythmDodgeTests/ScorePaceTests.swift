import XCTest
@testable import RhythmDodge

@MainActor
final class ScorePaceTests: XCTestCase {
    func testScoresAreKeptAtEvenStepsOfTheSong() {
        var pace = ScorePace()
        pace.record(score: 0, progress: 0.01)
        XCTAssertNil(pace.score(at: 0.01))
        pace.record(score: 1000, progress: 0.03)
        pace.record(score: 5000, progress: 0.5)
        pace.record(score: 9000, progress: 1)
        XCTAssertEqual(pace.scores.count, ScorePace.steps)
        XCTAssertEqual(pace.score(at: 0.03), 1000)
        XCTAssertEqual(pace.score(at: 0.25), 5000)
        XCTAssertEqual(pace.score(at: 1), 9000)
        pace.record(score: 10_000, progress: 1)
        XCTAssertEqual(pace.score(at: 1), 9000)
    }

    func testTheHUDShowsTheLeadUntilTheBestIsBeaten() {
        var board = ScoreBoard()
        board.record(.perfect)
        XCTAssertEqual(board.chaseText(best: 9000, lead: 400), "최고 기록보다 +400")
        XCTAssertEqual(board.chaseText(best: 9000, lead: 0), "최고 기록보다 +0")
        XCTAssertEqual(board.chaseText(best: 9000, lead: -600), "최고 기록보다 -600")
        XCTAssertEqual(board.chaseText(best: 9000), "최고까지 \(8000.formatted())")
        XCTAssertEqual(board.chaseText(best: 900, lead: 400), "신기록 달성 중!")
        XCTAssertNil(board.chaseText(best: 0, lead: 400))
    }

    func testTheNextGameRunsAgainstTheBestOne() throws {
        let name = "score-pace-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
        flow.start(autoPlays: true)
        guard case .playing(let first) = flow.screen else {
            return XCTFail("expected a game")
        }
        let duration = first.chart.duration
        for step in 0...20 {
            _ = first.frame(at: duration * Double(step) / 20)
            XCTAssertNil(first.lead)
        }
        flow.finish(cleared: true)
        XCTAssertEqual(store.pace(for: flow.song, difficulty: flow.difficulty)?.scores.count, ScorePace.steps)

        flow.start()
        guard case .playing(let second) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = second.frame(at: 0)
        XCTAssertNil(second.lead)
        _ = second.frame(at: duration * 0.25)
        XCTAssertLessThan(try XCTUnwrap(second.lead), 0)
        flow.showSelection()
        flow.settings.neverFails = true
        flow.start()
        guard case .playing(let casual) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = casual.frame(at: 0)
        _ = casual.frame(at: duration * 0.25)
        XCTAssertNil(casual.lead)
        flow.showSelection()
    }
}

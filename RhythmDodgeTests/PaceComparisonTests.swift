import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class PaceComparisonTests: XCTestCase {
    private func pace(_ scores: [Int]) -> ScorePace {
        var pace = ScorePace()
        for (index, score) in scores.enumerated() {
            pace.record(score: score, progress: (Double(index) + 1.01) / Double(ScorePace.steps))
        }
        return pace
    }

    func testTheWidestGapIsNamed() throws {
        let best = pace([100, 200, 300, 400, 500, 600])
        let behind = try XCTUnwrap(PaceComparison(current: pace([100, 200, 150, 350, 450]), best: best))
        XCTAssertEqual(behind.text, "곡의 6%에서 150점까지 뒤졌어요")
        let ahead = try XCTUnwrap(PaceComparison(current: pace([100, 200, 300, 400, 900, 990]), best: best))
        XCTAssertEqual(ahead.text, "곡의 10%에서 400점까지 앞섰어요")
        XCTAssertEqual(PaceComparison(current: best, best: best)?.text, "최고 기록과 똑같이 갔어요")
    }

    func testThereIsNothingToCompareWithoutEnoughPlay() {
        let long = pace([1, 2, 3, 4, 5])
        XCTAssertNil(PaceComparison(current: long, best: nil))
        XCTAssertNil(PaceComparison(current: pace([1, 2]), best: long))
        XCTAssertNil(PaceComparison(current: long, best: pace([1, 2])))
        XCTAssertEqual(PaceComparison.percent(ofStep: ScorePace.steps - 1), 100)
    }

    func testANewRecordIsComparedWithTheOldOne() throws {
        let name = "pace-chart-\(UUID().uuidString)"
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
        func play(autoPlays: Bool) throws -> GameResult {
            flow.start(autoPlays: autoPlays)
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            _ = session.frame(at: 0)
            for step in 1...60 {
                _ = session.frame(at: session.chart.duration * Double(step) / 60)
            }
            flow.finish(cleared: true)
            guard case .result(let result) = flow.screen else {
                throw UnexpectedScreen()
            }
            return result
        }
        XCTAssertNil(try play(autoPlays: true).paceComparison)
        let same = try XCTUnwrap(try play(autoPlays: true).paceComparison)
        XCTAssertEqual(same.current, same.best)
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class RecordTextTests: XCTestCase {
    private func result(_ perfects: Int, cleared: Bool = true) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect) }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board, progress: 0.5)
    }

    func testANewRecordShowsHowMuchItGrew() {
        var outcome = result(4)
        outcome.isNewRecord = true
        outcome.best = 4000
        XCTAssertEqual(outcome.recordText, "신기록!")
        outcome.previousBest = 2500
        XCTAssertEqual(outcome.recordText, "신기록! +\(1500.formatted())점")
    }

    func testALowerScoreShowsTheGap() {
        var outcome = result(3)
        outcome.previousBest = 4000
        outcome.best = 4000
        XCTAssertEqual(outcome.recordText, "최고 점수 \(4000.formatted()) · \(1000.formatted())점 차이")
        outcome.best = 3000
        XCTAssertEqual(outcome.recordText, "최고 점수 \(3000.formatted())")
    }

    func testAFailedRunShowsTheDistanceUntilTheSongIsCleared() {
        var outcome = result(1, cleared: false)
        XCTAssertEqual(outcome.recordText, "지금까지 가장 멀리 갔어요!")
        outcome.previousPercent = 80
        XCTAssertEqual(outcome.recordText, "가장 멀리 간 기록 80%")
        outcome.best = 4000
        XCTAssertEqual(outcome.recordText, "최고 점수 \(4000.formatted())")
        outcome.isUnranked = true
        XCTAssertEqual(outcome.recordText, "실패 없이 하기 · 기록 안 됨")
    }

    func testOnlySpecialResultsAreCelebrated() {
        var outcome = result(3)
        outcome.previousBest = 9000
        outcome.best = 9000
        XCTAssertFalse(outcome.deservesCelebration)
        outcome.unlockedSkins = [.diamond]
        XCTAssertTrue(outcome.deservesCelebration)
        outcome.unlockedSkins = []
        outcome.isNewRecord = true
        XCTAssertTrue(outcome.deservesCelebration)
        outcome.isUnranked = true
        XCTAssertFalse(outcome.deservesCelebration)
        XCTAssertTrue(result(1, cleared: false).deservesCelebration)
    }

    func testTheGameComparesWithTheScoreBeforeIt() throws {
        let name = "record-text-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        XCTAssertTrue(store.record(result(1)))
        let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
        flow.difficulty = .normal
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        guard case .result(let result) = flow.screen else {
            return XCTFail("expected a result")
        }
        XCTAssertEqual(result.previousBest, 1000)
        XCTAssertEqual(result.recordText, "신기록! +\((result.board.score - 1000).formatted())점")
    }
}

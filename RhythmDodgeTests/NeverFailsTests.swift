import XCTest
@testable import RhythmDodge

@MainActor
final class NeverFailsTests: XCTestCase {
    private var walls: Chart {
        let notes = (0..<8).map { Note(id: $0, kind: .obstacle, lane: .center, time: 1 + Double($0)) }
        return Chart(notes: notes, approachTime: 1, duration: 10)
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "never-fails-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    func testTheSongContinuesWithoutHealth() {
        var normal = GameEngine(chart: walls)
        XCTAssertEqual(normal.advance(to: 10).last, .finished(cleared: false))
        XCTAssertEqual(normal.board.obstacleHits, 5)
        var casual = GameEngine(chart: walls, neverFails: true)
        XCTAssertEqual(casual.advance(to: 10).last, .finished(cleared: true))
        XCTAssertEqual(casual.board.obstacleHits, 8)
        XCTAssertEqual(casual.board.health, 0)
    }

    func testNothingIsRecorded() throws {
        try withDefaults { defaults in
            let store = HighScoreStore(defaults: defaults)
            let streaks = DailyStreakStore(defaults: defaults)
            let flow = AppFlow(
                store: store,
                streaks: streaks,
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults)
            )
            flow.settings.neverFails = true
            flow.startDaily(autoPlays: true)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            guard case .result(let result) = flow.screen else {
                return XCTFail("expected a result")
            }
            XCTAssertTrue(result.isUnranked)
            XCTAssertFalse(result.isNewRecord)
            XCTAssertTrue(result.shareText.hasSuffix("실패 없이 하기"))
            XCTAssertGreaterThan(result.board.score, 0)
            XCTAssertEqual(store.best(for: result.song, difficulty: result.difficulty), 0)
            XCTAssertNil(store.bestRank(for: result.song, difficulty: result.difficulty))
            XCTAssertFalse(streaks.isCleared(on: .now))
            XCTAssertEqual(flow.progress, PlayerProgress())
        }
    }

    func testTheBestScoreIsOnlyChasedInRankedGames() throws {
        try withDefaults { defaults in
            let store = HighScoreStore(defaults: defaults)
            var board = ScoreBoard()
            board.record(.perfect)
            _ = store.record(GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board))
            let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
            flow.difficulty = .normal
            for (neverFails, expected) in [(false, 1000), (true, 0)] {
                flow.settings.neverFails = neverFails
                flow.start()
                guard case .playing(let session) = flow.screen else {
                    return XCTFail("expected a game")
                }
                XCTAssertEqual(session.best, expected)
            }
            flow.showSelection()
        }
    }

    func testTheChoiceIsSaved() throws {
        try withDefaults { defaults in
            let store = SettingsStore(defaults: defaults)
            XCTAssertFalse(store.load().neverFails)
            var settings = GameSettings()
            settings.neverFails = true
            store.save(settings)
            XCTAssertTrue(store.load().neverFails)
        }
    }
}

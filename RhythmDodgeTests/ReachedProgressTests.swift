import XCTest
@testable import RhythmDodge

@MainActor
final class ReachedProgressTests: XCTestCase {
    private func withStore(_ body: (HighScoreStore, UserDefaults) throws -> Void) throws {
        let name = "reached-progress-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(HighScoreStore(defaults: defaults), defaults)
    }

    private func result(_ progress: Double, cleared: Bool = false) -> GameResult {
        var board = ScoreBoard()
        board.record(.perfect)
        return GameResult(
            song: Song.library[0],
            difficulty: .normal,
            cleared: cleared,
            board: board,
            progress: progress
        )
    }

    func testOnlyFailedRunsShowHowFarTheyGot() {
        XCTAssertEqual(result(0.725).reachedPercent, 72)
        XCTAssertEqual(result(1).reachedPercent, 99)
        XCTAssertEqual(result(0).reachedPercent, 0)
        XCTAssertNil(result(1, cleared: true).reachedPercent)
        XCTAssertTrue(result(0.5).shareText.hasSuffix("곡의 50%까지"))
        XCTAssertFalse(result(1, cleared: true).shareText.contains("까지"))
    }

    func testOnlyAFartherRunReplacesTheRecord() throws {
        try withStore { store, defaults in
            let song = Song.library[0]
            XCTAssertNil(store.farthestPercent(for: song, difficulty: .normal))
            for (progress, expected) in [(0.5, 50), (0.25, 50), (0.75, 75)] {
                XCTAssertFalse(store.record(result(progress)))
                XCTAssertEqual(store.farthestPercent(for: song, difficulty: .normal), expected)
            }
            XCTAssertEqual(
                HighScoreStore(defaults: defaults).farthestPercent(for: song, difficulty: .normal),
                75
            )
            XCTAssertNil(store.farthestPercent(for: song, difficulty: .hard))
            XCTAssertNil(store.farthestPercent(for: Song.library[1], difficulty: .normal))
        }
    }

    func testTheListStopsShowingItOnceTheSongIsCleared() throws {
        try withStore { store, _ in
            let flow = AppFlow(store: store)
            flow.difficulty = .normal
            _ = store.record(result(0.5))
            XCTAssertEqual(flow.farthestPercent(for: Song.library[0]), 50)
            _ = store.record(result(1, cleared: true))
            XCTAssertNil(flow.farthestPercent(for: Song.library[0]))
        }
    }

    func testAFailedGameIsComparedWithTheLastOne() throws {
        try withStore { store, defaults in
            let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
            flow.difficulty = .normal
            var previous: Int?
            for (part, isFarthest) in [(0.25, true), (0.125, false), (0.5, true)] {
                flow.start(autoPlays: true)
                guard case .playing(let session) = flow.screen else {
                    return XCTFail("expected a game")
                }
                _ = session.frame(at: 0)
                _ = session.frame(at: session.chart.duration * part)
                XCTAssertEqual(session.reachedProgress, part, accuracy: 0.001)
                flow.finish(cleared: false)
                guard case .result(let result) = flow.screen else {
                    return XCTFail("expected a result")
                }
                XCTAssertEqual(result.previousPercent, previous)
                XCTAssertEqual(result.isFarthest, isFarthest)
                previous = store.farthestPercent(for: result.song, difficulty: result.difficulty)
            }
        }
    }

    func testPlayingWithoutFailingLeavesNoTrace() throws {
        try withStore { store, defaults in
            let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults))
            flow.settings.neverFails = true
            flow.start()
            flow.finish(cleared: false)
            guard case .result(let result) = flow.screen else {
                return XCTFail("expected a result")
            }
            XCTAssertFalse(result.isFarthest)
            XCTAssertNil(store.farthestPercent(for: result.song, difficulty: result.difficulty))
        }
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class SongRecordTests: XCTestCase {
    private func withStore(_ body: (HighScoreStore) throws -> Void) throws {
        let name = "song-record-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(HighScoreStore(defaults: defaults))
    }

    private func result(_ perfects: Int, _ difficulty: Difficulty, progress: Double = 1, cleared: Bool = true) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        return GameResult(
            song: Song.library[2],
            difficulty: difficulty,
            cleared: cleared,
            board: board,
            progress: progress
        )
    }

    func testAnUntouchedSongHasEveryDifficultyWithoutRuns() throws {
        try withStore { store in
            let record = store.songRecord(for: Song.library[2])
            XCTAssertEqual(record.levels.map(\.difficulty), Difficulty.allCases)
            XCTAssertTrue(record.levels.allSatisfy { $0.runs.isEmpty })
            XCTAssertEqual(record.levels[0].emptyText, "아직 기록이 없어요")
            XCTAssertEqual(record.levels[0].title, "쉬움")
            XCTAssertEqual(record.overview.clears, 0)
        }
    }

    func testRunsAreListedUnderTheirDifficulty() throws {
        try withStore { store in
            for perfects in [3, 5] {
                let played = result(perfects, .hard)
                _ = store.addRun(played, on: .now)
                _ = store.record(played)
            }
            _ = store.record(result(1, .master, progress: 0.42, cleared: false))
            let record = store.songRecord(for: Song.library[2])
            let hard = try XCTUnwrap(record.levels.first { $0.difficulty == .hard })
            XCTAssertEqual(hard.runs.map(\.score), [result(5, .hard).board.score, result(3, .hard).board.score])
            XCTAssertEqual(hard.title, "어려움 · 올 퍼펙트")
            let master = try XCTUnwrap(record.levels.first { $0.difficulty == .master })
            XCTAssertTrue(master.runs.isEmpty)
            XCTAssertEqual(master.emptyText, "42%까지 가 봤어요")
            XCTAssertEqual(record.overview.clears, 1)
        }
    }

    func testTheFlowListsEverySong() throws {
        try withStore { store in
            XCTAssertEqual(AppFlow(store: store).songRecords.map(\.song), Song.library)
        }
    }

    func testPracticeGuidesDoNotDependOnColors() {
        for stage in PracticeStage.allCases {
            XCTAssertFalse(stage.guide.contains("색"), stage.guide)
        }
    }
}

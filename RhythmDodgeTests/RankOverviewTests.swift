import XCTest
@testable import RhythmDodge

@MainActor
final class RankOverviewTests: XCTestCase {
    private func withStore(_ body: (HighScoreStore) throws -> Void) throws {
        let name = "rank-overview-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(HighScoreStore(defaults: defaults))
    }

    private func result(_ difficulty: Difficulty, cleared: Bool = true) -> GameResult {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        return GameResult(song: Song.library[0], difficulty: difficulty, cleared: cleared, board: board)
    }

    func testEachDifficultyShowsItsOwnRank() throws {
        try withStore { store in
            XCTAssertEqual(store.rankOverview(for: Song.library[0]), RankOverview(ranks: [nil, nil, nil, nil]))
            _ = store.record(result(.easy))
            _ = store.record(result(.hard, cleared: false))
            let overview = store.rankOverview(for: Song.library[0])
            XCTAssertEqual(overview, RankOverview(ranks: [.s, nil, nil, nil]))
            XCTAssertEqual(overview.clears, 1)
            XCTAssertEqual(overview.spokenText, "쉬움 S등급, 보통 아직 못 깸, 어려움 아직 못 깸, 마스터 아직 못 깸")
            XCTAssertEqual(store.rankOverview(for: Song.library[1]).clears, 0)
        }
    }

    func testTheProgressCountsEverySongAndDifficulty() throws {
        try withStore { store in
            let flow = AppFlow(store: store)
            let total = Song.library.count * Difficulty.allCases.count
            XCTAssertEqual(flow.clearProgressText, "클리어 0/\(total)")
            _ = store.record(result(.easy))
            _ = store.record(result(.easy))
            _ = store.record(result(.normal))
            XCTAssertEqual(flow.clearProgressText, "클리어 2/\(total)")
        }
    }
}

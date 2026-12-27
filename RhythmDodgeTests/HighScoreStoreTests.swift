import XCTest
@testable import RhythmDodge

@MainActor
final class HighScoreStoreTests: XCTestCase {
    private func withStore(_ body: (HighScoreStore, UserDefaults) -> Void) throws {
        let name = "high-score-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        body(HighScoreStore(defaults: defaults), defaults)
        defaults.removePersistentDomain(forName: name)
    }

    private func result(
        _ perfects: Int,
        goods: Int = 0,
        cleared: Bool = true,
        difficulty: Difficulty = .normal
    ) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect) }
        (0..<goods).forEach { _ in board.record(.good) }
        return GameResult(song: Song.library[0], difficulty: difficulty, cleared: cleared, board: board)
    }

    func testOnlyHigherScoresReplaceTheBest() throws {
        try withStore { store, _ in
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .normal), 0)
            XCTAssertTrue(store.record(result(3)))
            XCTAssertFalse(store.record(result(3)))
            XCTAssertFalse(store.record(result(2)))
            XCTAssertTrue(store.record(result(4)))
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .normal), 4000)
        }
    }

    func testTheBestFiveRunsAreKeptInOrder() throws {
        try withStore { store, _ in
            let song = Song.library[0]
            let day = Date(timeIntervalSince1970: 1_798_300_800)
            XCTAssertEqual(store.topRuns(for: song, difficulty: .normal), [])
            XCTAssertNil(store.addRun(result(9, cleared: false), on: day))
            XCTAssertEqual(store.addRun(result(3), on: day), 1)
            XCTAssertEqual(store.addRun(result(5), on: day), 1)
            XCTAssertEqual(store.addRun(result(4), on: day), 2)
            XCTAssertEqual(store.addRun(result(4), on: day), 3)
            XCTAssertEqual(store.addRun(result(2), on: day), 5)
            XCTAssertNil(store.addRun(result(1), on: day))
            XCTAssertEqual(store.addRun(result(6), on: day), 1)
            let runs = store.topRuns(for: song, difficulty: .normal)
            XCTAssertEqual(runs.map(\.score), [6000, 5000, 4000, 4000, 3000])
            XCTAssertEqual(runs.first, RankedRun(score: 6000, rank: "S", date: day))
            XCTAssertEqual(store.topRuns(for: song, difficulty: .hard), [])
        }
    }

    func testABestScoreFromBeforeTheListIsTheFirstRun() throws {
        try withStore { store, _ in
            _ = store.record(result(4))
            XCTAssertEqual(
                store.topRuns(for: Song.library[0], difficulty: .normal),
                [RankedRun(score: 4000, rank: "S", date: nil)]
            )
            XCTAssertEqual(store.addRun(result(2), on: .now), 2)
            XCTAssertEqual(store.topRuns(for: Song.library[0], difficulty: .normal).map(\.score), [4000, 2000])
        }
    }

    func testFailedRunsAreNotRecorded() throws {
        try withStore { store, _ in
            XCTAssertFalse(store.record(result(5, cleared: false)))
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .normal), 0)
        }
    }

    func testSongsAndDifficultiesAreSeparate() throws {
        try withStore { store, _ in
            _ = store.record(result(2, difficulty: .hard))
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .hard), 2000)
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .easy), 0)
            XCTAssertEqual(store.best(for: Song.library[1], difficulty: .hard), 0)
        }
    }

    func testBestSurvivesANewStore() throws {
        try withStore { store, defaults in
            _ = store.record(result(6))
            XCTAssertEqual(HighScoreStore(defaults: defaults).best(for: Song.library[0], difficulty: .normal), 6000)
        }
    }

    func testOnlyTheDailyBeingPlayedIsKept() throws {
        try withStore { store, defaults in
            let days = [0.0, 86_400, 172_800].map { DailyChallenge(date: Date(timeIntervalSince1970: 1_798_000_000 + $0)) }
            var board = ScoreBoard()
            board.record(.perfect)
            for daily in days {
                _ = store.record(
                    GameResult(song: daily.song, difficulty: daily.difficulty, cleared: true, board: board)
                )
            }
            _ = store.record(result(3))
            store.forgetDailies(except: days[2].song)
            XCTAssertEqual(days.map { store.best(for: $0.song, difficulty: $0.difficulty) }, [0, 0, 1000])
            XCTAssertEqual(store.best(for: Song.library[0], difficulty: .normal), 3000)
            XCTAssertNotNil(store.bestRank(for: days[2].song, difficulty: days[2].difficulty))
        }
    }

    func testRanksAreOrderedFromFailedToS() {
        XCTAssertEqual(GameResult.Rank.allCases.sorted(), [.failed, .c, .b, .a, .s])
    }

    func testTheBestRankIsKeptSeparatelyFromTheScore() throws {
        try withStore { store, defaults in
            let song = Song.library[0]
            XCTAssertNil(store.bestRank(for: song, difficulty: .normal))
            _ = store.record(result(20, goods: 20))
            XCTAssertEqual(store.bestRank(for: song, difficulty: .normal), .b)
            XCTAssertFalse(store.record(result(5)))
            XCTAssertEqual(store.bestRank(for: song, difficulty: .normal), .s)
            XCTAssertTrue(store.record(result(30, goods: 30)))
            XCTAssertEqual(HighScoreStore(defaults: defaults).bestRank(for: song, difficulty: .normal), .s)
            XCTAssertNil(store.bestRank(for: song, difficulty: .hard))
        }
    }

    func testFailedRunsLeaveNoRank() throws {
        try withStore { store, _ in
            _ = store.record(result(5, cleared: false))
            XCTAssertNil(store.bestRank(for: Song.library[0], difficulty: .normal))
        }
    }

    func testFlowShowsTheRankOfTheChosenDifficulty() throws {
        try withStore { store, _ in
            _ = store.record(result(5, difficulty: .hard))
            let flow = AppFlow(store: store)
            flow.difficulty = .hard
            XCTAssertEqual(flow.bestRank(for: Song.library[0]), .s)
            flow.difficulty = .easy
            XCTAssertNil(flow.bestRank(for: Song.library[0]))
        }
    }

    func testFlowMarksNewRecords() throws {
        try withStore { store, _ in
            let flow = AppFlow(store: store)
            for expected in [true, false] {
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
                XCTAssertEqual(result.isNewRecord, expected)
                XCTAssertEqual(result.best, result.board.score)
            }
            XCTAssertGreaterThan(flow.best(for: flow.song), 0)
        }
    }
}

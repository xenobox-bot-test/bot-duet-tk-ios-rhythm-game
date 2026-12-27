import XCTest
@testable import RhythmDodge

@MainActor
final class NextGoalTests: XCTestCase {
    private func candidate(_ index: Int, _ rank: GameResult.Rank? = nil, percent: Int? = nil) -> NextGoal.Candidate {
        NextGoal.Candidate(song: Song.library[index], rank: rank, farthestPercent: percent)
    }

    func testTheSongClosestToItsEndComesFirst() {
        let goal = NextGoal.pick(from: [candidate(0, .c), candidate(1), candidate(2, percent: 40), candidate(3, percent: 80)])
        XCTAssertEqual(goal?.song, Song.library[3])
        XCTAssertEqual(goal?.text, "\(Song.library[3].title) 80%까지 갔어요. 끝까지 가 보기")
    }

    func testANewSongComesBeforeABetterRank() {
        let goal = NextGoal.pick(from: [candidate(0, .c), candidate(1), candidate(2)])
        XCTAssertEqual(goal?.song, Song.library[1])
        XCTAssertEqual(goal?.text, "\(Song.library[1].title) 처음 해 보기")
    }

    func testTheLowestRankIsRaisedByOne() {
        let goal = NextGoal.pick(from: [candidate(0, .a), candidate(1, .b), candidate(2, .b), candidate(3, .s)])
        XCTAssertEqual(goal?.song, Song.library[1])
        XCTAssertEqual(goal?.text, "\(Song.library[1].title) A등급에 도전하기")
    }

    func testThereIsNoGoalWhenEverythingIsS() {
        XCTAssertNil(NextGoal.pick(from: [candidate(0, .s), candidate(1, .s)]))
        XCTAssertNil(NextGoal.pick(from: []))
    }

    func testTheGoalFollowsTheRecordsOfTheChosenDifficulty() throws {
        let name = "next-goal-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let progress = PlayerProgressStore(defaults: defaults)
        XCTAssertNil(AppFlow(store: store, progressStore: progress).nextGoal)
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        _ = store.record(GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board))
        progress.save(PlayerProgress(clears: 1))
        let flow = AppFlow(store: store, progressStore: progress)
        flow.difficulty = .normal
        XCTAssertEqual(flow.nextGoal?.song, Song.library[1])
        flow.difficulty = .easy
        XCTAssertEqual(flow.nextGoal?.song, Song.library[0])
    }
}

import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class RivalScoreTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "rival-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults),
                selectionStore: SelectionStore(defaults: defaults)
            ),
            store
        )
    }

    private func target(in flow: AppFlow) throws -> FriendTarget? {
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session.target
    }

    func testAScoreIsKeptForOneSongAndDifficulty() throws {
        try withFlow { flow, _ in
            let song = Song.library[1]
            flow.save(rival: 5000, for: song, difficulty: .hard)
            XCTAssertEqual(flow.rival(for: song, difficulty: .hard), 5000)
            XCTAssertNil(flow.rival(for: song, difficulty: .easy))
            XCTAssertNil(flow.rival(for: Song.library[0], difficulty: .hard))
            flow.save(rival: nil, for: song, difficulty: .hard)
            XCTAssertNil(flow.rival(for: song, difficulty: .hard))
        }
    }

    func testTheScoreIsChasedUntilItIsBeaten() throws {
        try withFlow { flow, store in
            XCTAssertNil(try target(in: flow))
            flow.save(rival: 10, for: flow.song, difficulty: flow.difficulty)
            XCTAssertEqual(try target(in: flow), FriendTarget(score: 10))
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            guard case .result(let result) = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertEqual(result.target?.score, 10)
            XCTAssertGreaterThan(store.best(for: flow.song, difficulty: flow.difficulty), 10)
            XCTAssertNil(try target(in: flow))
        }
    }

    func testTheListShowsHowMuchIsLeft() throws {
        try withFlow { flow, store in
            let song = Song.library[1]
            XCTAssertNil(flow.rivalGap(for: song))
            flow.save(rival: 5_000, for: song, difficulty: flow.difficulty)
            XCTAssertEqual(flow.rivalGap(for: song), 5_000)
            var board = ScoreBoard()
            board.record(.perfect)
            _ = store.record(GameResult(song: song, difficulty: flow.difficulty, cleared: true, board: board))
            XCTAssertEqual(flow.rivalGap(for: song), 5_000 - board.score)
            flow.save(rival: board.score, for: song, difficulty: flow.difficulty)
            XCTAssertNil(flow.rivalGap(for: song))
        }
    }

    func testASharedResultBecomesAScoreToBeat() throws {
        var board = ScoreBoard()
        for _ in 0..<12 {
            board.record(.perfect)
        }
        let song = Song.library[2]
        var result = GameResult(song: song, difficulty: .hard, cleared: true, board: board)
        let invite = try XCTUnwrap(RivalInvite(text: "나 이만큼 했어\n\(result.shareText)\n이겨 봐"))
        XCTAssertEqual(invite, RivalInvite(song: song, difficulty: .hard, score: board.score))
        XCTAssertTrue(invite.savedText.contains(board.score.formatted()))
        result.challenges = [.strict, .hidden]
        XCTAssertEqual(RivalInvite(text: result.shareText), invite)
        result.challenges = [.shuffled]
        XCTAssertNil(RivalInvite(text: result.shareText))
        result.challenges = []
        result.isUnranked = true
        XCTAssertNil(RivalInvite(text: result.shareText))
        XCTAssertNil(RivalInvite(text: "점심 먹었어? 12,000점"))
        XCTAssertNil(RivalInvite(text: ""))
    }

    func testEverySongCanBeRead() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let text = "Rhythm Dodge \(song.title)(\(difficulty.title)) 1,234점 · A등급"
                XCTAssertEqual(RivalInvite(text: text), RivalInvite(song: song, difficulty: difficulty, score: 1234))
            }
        }
    }

    func testShuffledNotesCannotBeCompared() throws {
        try withFlow { flow, _ in
            flow.save(rival: 10, for: flow.song, difficulty: flow.difficulty)
            flow.settings.shufflesNotes = true
            XCTAssertNil(try target(in: flow))
        }
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class SharedRunTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func run(score: Int, lane: Lane = .left, time: TimeInterval = 0, noteSeed: UInt64? = nil) -> SavedRun {
        SavedRun(
            score: score,
            inputs: [PlayedInput(action: .tap, lane: lane, inputTime: time, engineTime: time)],
            inputOffset: 0.01,
            rules: GameRules(savesFever: true),
            isMirrored: false,
            speed: .fast,
            noteSeed: noteSeed
        )
    }

    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "shared-run-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: folder)
        }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            settingsStore: SettingsStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults),
            friendRunStore: SavedRunStore(folder: folder)
        )
        try body(flow, store)
    }

    private func startedGame(in flow: AppFlow) throws -> GameSession {
        flow.start()
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    func testARunTravelsInAFile() throws {
        let song = Song.library[3]
        for version in [song, try XCTUnwrap(song.turbo)] {
            let sent = try XCTUnwrap(SharedRun(run: run(score: 1200), song: version, difficulty: .hard))
            let received = try XCTUnwrap(SharedRun(data: try XCTUnwrap(sent.data)))
            XCTAssertEqual(received, sent)
            XCTAssertEqual(received.song, version)
            XCTAssertTrue(received.savedText.contains(version.title))
        }
    }

    func testOnlyRunsThatCanBeRepeatedAreShared() {
        let song = Song.library[0]
        XCTAssertNil(SharedRun(run: run(score: 10, noteSeed: 4), song: song, difficulty: .easy))
        XCTAssertNil(SharedRun(run: run(score: 10), song: DailyChallenge(date: .now).song, difficulty: .easy))
    }

    func testBrokenFilesAreRefused() throws {
        let song = Song.library[0]
        XCTAssertNil(SharedRun(data: Data("hello".utf8)))
        XCTAssertNil(SharedRun(data: Data()))
        let endless = try XCTUnwrap(SharedRun(run: run(score: 10, time: .infinity), song: song, difficulty: .easy))
        XCTAssertNil(SharedRun(data: try XCTUnwrap(endless.data)))
        let empty = try XCTUnwrap(SharedRun(run: run(score: 0), song: song, difficulty: .easy))
        XCTAssertNil(SharedRun(data: try XCTUnwrap(empty.data)))
    }

    func testAFriendsShadowRunsUntilTheirScoreIsBeaten() throws {
        try withFlow { flow, store in
            let song = flow.song
            let sent = try XCTUnwrap(SharedRun(run: run(score: 1500), song: song, difficulty: flow.difficulty))
            XCTAssertNil(try startedGame(in: flow).ghostLane)
            XCTAssertNotNil(flow.addFriendRun(from: try XCTUnwrap(sent.data)))
            XCTAssertTrue(flow.settings.showsGhost)
            XCTAssertEqual(flow.rival(for: song, difficulty: flow.difficulty), 1500)
            let race = try startedGame(in: flow)
            XCTAssertTrue(race.isRacingFriend)
            XCTAssertEqual(race.ghostLane, .left)

            var board = ScoreBoard()
            board.record(.perfect, offset: 0)
            board.record(.perfect, offset: 0)
            XCTAssertGreaterThan(board.score, 1500)
            _ = store.record(GameResult(song: song, difficulty: flow.difficulty, cleared: true, board: board))
            XCTAssertFalse(try startedGame(in: flow).isRacingFriend)
        }
    }

    func testAPlayIsScoredAgainThroughTheSong() throws {
        let song = Song.library[0]
        let plain = SavedRun(
            score: 1,
            inputs: [],
            inputOffset: 0,
            rules: GameRules(),
            isMirrored: false,
            speed: .normal,
            noteSeed: nil
        )
        let chart = plain.chart(of: song, .easy)
        var player = AutoPlayer(chart: chart)
        let inputs = player.movesDue(at: chart.duration).map {
            PlayedInput(action: .tap, lane: $0.lane, inputTime: $0.time, engineTime: $0.time)
        }
        var engine = GameEngine(chart: chart)
        for input in inputs {
            _ = engine.play(input)
        }
        _ = engine.advance(to: chart.duration)
        let perfect = SavedRun(
            score: engine.board.score,
            inputs: inputs,
            inputOffset: 0,
            rules: GameRules(),
            isMirrored: false,
            speed: .normal,
            noteSeed: nil
        )
        let pace = perfect.pace(of: song, .easy)
        XCTAssertEqual(pace.scores.count, ScorePace.steps)
        XCTAssertEqual(pace.scores, pace.scores.sorted())
        XCTAssertEqual(pace.scores.last, engine.board.score)
        XCTAssertGreaterThan(engine.board.score, 0)
    }

    func testTheLeadOverTheFriendIsShownWhilePlaying() throws {
        try withFlow { flow, _ in
            let sent = try XCTUnwrap(SharedRun(run: run(score: 1500), song: flow.song, difficulty: flow.difficulty))
            XCTAssertNotNil(flow.addFriendRun(from: try XCTUnwrap(sent.data)))
            let race = try startedGame(in: flow)
            _ = race.frame(at: 0)
            XCTAssertEqual(race.chaseText, "친구까지 \(1500.formatted())")
            XCTAssertFalse(race.isAhead)
            _ = race.frame(at: race.chart.duration * 0.1)
            let lead = try XCTUnwrap(race.lead)
            XCTAssertEqual(race.chaseText, FriendTarget(score: 1500).chaseText(for: race.board.score, lead: lead))
            XCTAssertEqual(race.isAhead, lead >= 0)
        }
    }

    func testTheLeadIsWrittenWithItsSign() {
        let friend = FriendTarget(score: 5000)
        XCTAssertEqual(friend.chaseText(for: 100, lead: 1200), "친구 그림자보다 +\(1200.formatted())")
        XCTAssertEqual(friend.chaseText(for: 100, lead: -300), "친구 그림자보다 -300")
        XCTAssertEqual(friend.chaseText(for: 6000, lead: 900), "친구를 앞섰어요!")
    }

    func testRulesThatCouldBreakTheGameAreRefused() throws {
        var rules = GameRules()
        XCTAssertTrue(rules.isPlayable)
        XCTAssertTrue(DailyRule.allCases.allSatisfy { $0.rules.isPlayable })
        rules.feverGain = .max
        XCTAssertFalse(rules.isPlayable)
        rules = GameRules(obstacleDamage: .min)
        XCTAssertFalse(rules.isPlayable)
    }

    func testClearingTheFriendsScoreRemovesTheShadow() throws {
        try withFlow { flow, _ in
            let sent = try XCTUnwrap(SharedRun(run: run(score: 1500), song: flow.song, difficulty: flow.difficulty))
            XCTAssertNotNil(flow.addFriendRun(from: try XCTUnwrap(sent.data)))
            flow.save(rival: nil, for: flow.song, difficulty: flow.difficulty)
            XCTAssertNil(try startedGame(in: flow).ghostLane)
        }
    }

    func testAWrongFileChangesNothing() throws {
        try withFlow { flow, _ in
            XCTAssertNil(flow.addFriendRun(from: Data("hello".utf8)))
            XCTAssertFalse(flow.settings.showsGhost)
        }
    }
}

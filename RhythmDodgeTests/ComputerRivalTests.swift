import XCTest
@testable import RhythmDodge

@MainActor
final class ComputerRivalTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "computer-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
        try body(flow, store)
    }

    private func session(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func result(in flow: AppFlow) throws -> GameResult {
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    private func finishedEngine(of rival: ComputerRival, _ song: Song, _ difficulty: Difficulty) -> GameEngine {
        var engine = GameEngine(chart: rival.run.chart(of: song, difficulty))
        for input in rival.run.inputs {
            _ = engine.play(input)
        }
        _ = engine.advance(to: engine.chart.duration)
        return engine
    }

    func testTheComputerPlaysAsWellAsItsRank() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                for rank in ComputerRival.ranks {
                    let rival = ComputerRival(song: song, difficulty: difficulty, rank: rank)
                    let engine = finishedEngine(of: rival, song, difficulty)
                    let name = "\(song.id) \(difficulty.rawValue) \(rank.rawValue) \(engine.board.accuracy)"
                    XCTAssertEqual(engine.phase, .cleared, name)
                    XCTAssertEqual(engine.board.rank, rank, name)
                    XCTAssertEqual(engine.board.obstacleHits, 0, name)
                    XCTAssertEqual(engine.board.score, rival.run.score, name)
                }
            }
        }
    }

    func testAStrongerComputerScoresMore() {
        for song in Song.library {
            let scores = ComputerRival.ranks.map { ComputerRival(song: song, difficulty: .normal, rank: $0).run.score }
            XCTAssertEqual(scores, scores.sorted(), song.id)
            XCTAssertEqual(Set(scores).count, scores.count, song.id)
        }
    }

    func testTheSameComputerPlaysTheSameWay() {
        let song = Song.library[2]
        let first = ComputerRival(song: song, difficulty: .hard, rank: .a)
        XCTAssertEqual(first, ComputerRival(song: song, difficulty: .hard, rank: .a))
        XCTAssertEqual(ComputerRival(song: song, difficulty: .hard, rank: .failed).rank, .c)
        XCTAssertEqual(first.stronger(after: first.run.score + 1), .s)
        XCTAssertNil(first.stronger(after: first.run.score))
        XCTAssertNil(ComputerRival(song: song, difficulty: .hard, rank: .s).stronger(after: .max))
    }

    func testTheComputerIsNamedInTheTexts() {
        let target = FriendTarget(score: 5000, rival: ComputerRival.name)
        XCTAssertEqual(target.chaseText(for: 100, lead: -300), "컴퓨터보다 -300")
        XCTAssertEqual(target.chaseText(for: 5001, lead: 10), "컴퓨터보다 앞섰어요!")
        XCTAssertEqual(target.resultText(for: 5000), "컴퓨터와 점수가 같아요")
        XCTAssertEqual(target.resultText(for: 6000), "컴퓨터보다 \(1000.formatted())점 높아요!")
        XCTAssertEqual(target.resultText(for: 4000), "컴퓨터를 이기려면 \(1000.formatted())점이 더 필요해요")
    }

    func testARaceStartsFromTheSongMenu() throws {
        try withFlow { flow, _ in
            let song = Song.library[3]
            XCTAssertFalse(flow.settings.showsGhost)
            flow.settings.shufflesNotes = true
            flow.perform(.race, on: song)
            let race = try session(in: flow)
            let computer = ComputerRival(song: song, difficulty: flow.difficulty, rank: .c)
            XCTAssertEqual(flow.song, song)
            XCTAssertTrue(race.isRacingFriend)
            XCTAssertEqual(race.target, computer.target)
            XCTAssertEqual(race.intro?.detail, computer.introText)
            XCTAssertEqual(race.ghostLane, .center)
            flow.restart()
            XCTAssertEqual(try session(in: flow).target, computer.target)
            flow.start()
            XCTAssertFalse(try session(in: flow).isRacingFriend)
        }
    }

    func testTheLevelOfTheComputerCanBeChosen() throws {
        XCTAssertEqual(
            ComputerRival.ranks.map { ComputerRival.title(for: $0, matching: .a) },
            ["C등급", "B등급", "A등급 · 내 실력", "S등급"]
        )
        XCTAssertEqual(ComputerRival.title(for: .c, matching: nil), "C등급 · 내 실력")
        try withFlow { flow, _ in
            let song = Song.library[4]
            flow.race(on: song, against: .s)
            let expected = ComputerRival(song: song, difficulty: flow.difficulty, rank: .s)
            XCTAssertEqual(flow.song, song)
            XCTAssertEqual(try session(in: flow).target, expected.target)
        }
    }

    func testWinningOffersAStrongerComputer() throws {
        try withFlow { flow, store in
            flow.startRace(autoPlays: true)
            let race = try session(in: flow)
            let score = try XCTUnwrap(race.target?.score)
            _ = race.frame(at: 0)
            _ = race.frame(at: race.chart.duration)
            flow.finish(cleared: true)
            let won = try result(in: flow)
            XCTAssertGreaterThan(won.board.score, score)
            XCTAssertEqual(won.target?.score, score)
            XCTAssertEqual(won.strongerRival, .b)
            XCTAssertEqual(won.computerRecord, "1승 0패")
            XCTAssertEqual(store.best(for: flow.song, difficulty: flow.difficulty), won.board.score)
            flow.raceStronger()
            let next = try session(in: flow)
            XCTAssertGreaterThan(try XCTUnwrap(next.target?.score), score)
        }
    }

    func testLosingKeepsTheSameComputer() throws {
        try withFlow { flow, _ in
            flow.startRace()
            let score = try XCTUnwrap(try session(in: flow).target?.score)
            flow.finish(cleared: false)
            let lost = try result(in: flow)
            XCTAssertNil(lost.strongerRival)
            XCTAssertEqual(lost.computerRecord, "0승 1패")
            XCTAssertEqual(flow.stats.computerWins, 0)
            XCTAssertEqual(lost.target?.score, score)
            flow.raceStronger()
            XCTAssertEqual(try result(in: flow), lost)
            flow.restart()
            XCTAssertEqual(try session(in: flow).target?.score, score)
        }
    }

    func testTheRaceAlsoRunsWhenThePlayerNeverFails() throws {
        try withFlow { flow, _ in
            flow.settings.neverFails = true
            flow.startRace()
            XCTAssertTrue(try session(in: flow).isRacingFriend)
            XCTAssertNotNil(try session(in: flow).target)
            flow.finish(cleared: true)
            XCTAssertNotNil(try result(in: flow).target)
            XCTAssertNil(try result(in: flow).computerRecord)
            XCTAssertNil(flow.stats.computerRecord)
        }
    }

    func testTenWinsEarnAnAchievement() {
        var stats = PlayerStats()
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard())
        stats.add(result, seconds: 1)
        XCTAssertNil(stats.computerRecord)
        result.beatsComputer = true
        for _ in 1..<Achievement.computer.target {
            stats.add(result, seconds: 1)
        }
        XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.computer))
        stats.add(result, seconds: 1)
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.computer))
        result.beatsComputer = false
        stats.add(result, seconds: 1)
        XCTAssertEqual(stats.computerRecord, "10승 1패")
    }

    func testPracticeAfterARaceIsAlone() throws {
        try withFlow { flow, _ in
            flow.startRace(autoPlays: true)
            let race = try session(in: flow)
            _ = race.frame(at: 0)
            _ = race.frame(at: race.chart.duration * 0.6)
            flow.practiceFromHere()
            let practice = try session(in: flow)
            XCTAssertGreaterThan(practice.startTime, 0)
            XCTAssertNil(practice.target)
            XCTAssertNil(practice.ghostLane)
            flow.startWholeSong()
            XCTAssertTrue(try session(in: flow).isRacingFriend)
        }
    }
}

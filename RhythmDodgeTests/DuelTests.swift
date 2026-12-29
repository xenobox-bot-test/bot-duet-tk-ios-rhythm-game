import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class DuelTests: XCTestCase {
    private func result(_ perfects: Int) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
    }

    func testTheHigherScoreWins() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        XCTAssertEqual(duel.player, 1)
        XCTAssertNil(duel.target)
        XCTAssertEqual(duel.introText, "1번 차례 · 보통")
        duel.add(result(3))
        XCTAssertEqual(duel.player, 2)
        XCTAssertFalse(duel.isFinished)
        XCTAssertNil(duel.winner)
        XCTAssertNil(duel.result(of: 2))
        XCTAssertEqual(duel.target?.score, result(3).board.score)
        XCTAssertEqual(duel.outcomeText, "이제 2번 차례예요")
        duel.add(result(5))
        XCTAssertTrue(duel.isFinished)
        XCTAssertEqual(duel.winner, 2)
        XCTAssertEqual(duel.outcomeText, "2번 승리!")
        let gap = result(5).board.score - result(3).board.score
        XCTAssertEqual(duel.detailText, "\(gap.formatted())점 차이로 이겼어요")
        XCTAssertNil(duel.seriesText)
        XCTAssertNil(duel.target)
        let finished = duel
        duel.add(result(9))
        XCTAssertEqual(duel, finished)
    }

    func testARematchSwapsTheOrderAndKeepsTheWins() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(3))
        duel.add(result(5))
        duel = duel.rematch()
        XCTAssertEqual(duel.player, 2)
        duel.add(result(2))
        XCTAssertEqual(duel.player, 1)
        XCTAssertEqual(duel.result(of: 2)?.board.maxCombo, 2)
        XCTAssertNil(duel.result(of: 1))
        duel.add(result(6))
        XCTAssertEqual(duel.winner, 1)
        XCTAssertEqual(duel.result(of: 1)?.board.maxCombo, 6)
        XCTAssertEqual(duel.seriesText, "1번 1승 · 2번 1승")
    }

    func testTheFirstToWinTwiceIsTheChampion() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(3))
        duel.add(result(5))
        XCTAssertNil(duel.champion)
        duel = duel.rematch()
        duel.add(result(2))
        duel.add(result(6))
        XCTAssertNil(duel.champion)
        duel = duel.rematch()
        XCTAssertNil(duel.champion)
        duel.add(result(1))
        duel.add(result(4))
        XCTAssertEqual(duel.champion, 2)
        XCTAssertEqual(duel.outcomeText, "2번 최종 승리!")
        XCTAssertEqual(duel.detailText, "2 대 1로 먼저 두 번 이겼어요")
        duel = duel.rematch()
        XCTAssertEqual(duel.wins, [1: 0, 2: 0])
        XCTAssertEqual(duel.player, 2)
    }

    func testTheLengthDecidesHowManyWinsAreNeeded() {
        var short = Duel(song: Song.library[0], difficulty: .normal, length: .one)
        short.add(result(5))
        short.add(result(3))
        XCTAssertEqual(short.champion, 1)
        XCTAssertEqual(short.outcomeText, "1번 최종 승리!")
        let gap = result(5).board.score - result(3).board.score
        XCTAssertEqual(short.detailText, "\(gap.formatted())점 차이로 이겼어요")
        XCTAssertEqual(short.rematch().length, .one)

        var long = Duel(song: Song.library[0], difficulty: .normal)
        XCTAssertEqual(long.length, .two)
        long.add(result(5))
        XCTAssertTrue(long.canChangeLength)
        long.change(.three)
        long.add(result(3))
        XCTAssertFalse(long.canChangeLength)
        long.change(.one)
        XCTAssertEqual(long.length, .three)
        long = long.rematch()
        long.add(result(2))
        long.add(result(6))
        XCTAssertNil(long.champion)
        long = long.rematch()
        long.add(result(6))
        long.add(result(2))
        XCTAssertEqual(long.champion, 1)
        XCTAssertEqual(long.detailText, "3 대 0으로 먼저 세 번 이겼어요")
    }

    func testTheChosenLengthIsKept() throws {
        let name = "duel-length-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SelectionStore(defaults: defaults)
        XCTAssertEqual(store.duelLength, .two)
        store.save(.three)
        XCTAssertEqual(store.duelLength, .three)
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults), selectionStore: store)
        XCTAssertEqual(flow.duelLength, .three)
        flow.setDuel(.one)
        XCTAssertEqual(flow.duelLength, .three)
    }

    func testWinningTwiceInARowEndsTheDuelEarly() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(5))
        duel.add(result(3))
        duel = duel.rematch()
        duel.add(result(2))
        duel.add(result(6))
        XCTAssertEqual(duel.champion, 1)
        XCTAssertEqual(duel.detailText, "2 대 0으로 먼저 두 번 이겼어요")
    }

    func testTheLoserCanGetMorePointsInTheNextGame() throws {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(5))
        duel.add(result(3))
        XCTAssertEqual(duel.loser, 2)
        XCTAssertNil(duel.rematch().boostedPlayer)
        duel = duel.rematch(boostingLoser: true)
        XCTAssertEqual(duel.boostedPlayer, 2)
        XCTAssertEqual(duel.introText, "2번 차례 · 보통 · 점수 20% 더 받기")
        duel.add(result(5))
        let raw = result(5).board.score
        XCTAssertEqual(duel.points(of: 2), raw * 120 / 100)
        XCTAssertEqual(duel.target?.score, raw * 120 / 100)
        duel.add(result(5))
        XCTAssertEqual(duel.points(of: 1), raw)
        XCTAssertEqual(duel.winner, 2)
        XCTAssertEqual(duel.detailText, "\((raw * 120 / 100 - raw).formatted())점 차이로 이겼어요")
    }

    func testTheTargetOfABoostedPlayerIsTheScoreThatStillLoses() throws {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(3))
        duel.add(result(5))
        duel = duel.rematch(boostingLoser: true)
        XCTAssertEqual(duel.boostedPlayer, 1)
        duel.add(result(6))
        let rival = result(6).board.score
        let target = try XCTUnwrap(duel.target?.score)
        XCTAssertLessThan(target, rival)
        XCTAssertLessThanOrEqual(target * 120 / 100, rival)
        XCTAssertGreaterThan((target + 1) * 120 / 100, rival)
        XCTAssertEqual(duel.introText, "1번 차례 · \(target.formatted())점을 넘어 보세요 · 점수 20% 더 받기")
    }

    func testADrawKeepsTheBoost() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(5))
        duel.add(result(3))
        duel = duel.rematch(boostingLoser: true)
        duel.add(result(0))
        duel.add(result(0))
        XCTAssertNil(duel.winner)
        XCTAssertEqual(duel.rematch(boostingLoser: true).boostedPlayer, 2)
    }

    func testADrawDoesNotCountTowardTheTitle() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(3))
        duel.add(result(5))
        duel = duel.rematch()
        duel.add(result(4))
        duel.add(result(4))
        XCTAssertNil(duel.champion)
        XCTAssertEqual(duel.outcomeText, "비겼어요!")
        XCTAssertEqual(duel.wins, [1: 0, 2: 1])
    }

    func testTheSameScoreIsADraw() {
        var duel = Duel(song: Song.library[0], difficulty: .normal)
        duel.add(result(4))
        duel.add(result(4))
        XCTAssertNil(duel.winner)
        XCTAssertEqual(duel.outcomeText, "비겼어요!")
        XCTAssertEqual(duel.detailText, "점수가 똑같아요")
        XCTAssertNil(duel.seriesText)
    }

    func testTheChaseNamesTheOtherPlayer() {
        let target = FriendTarget(score: 1500, rival: "1번")
        XCTAssertEqual(target.chaseText(for: 500), "1번까지 \(1000.formatted())")
        XCTAssertEqual(target.chaseText(for: 1501), "1번보다 앞섰어요!")
        XCTAssertEqual(FriendTarget(score: 1500).chaseText(for: 1501), "친구를 앞섰어요!")
        XCTAssertNil(FriendTarget(text: "1500")?.rival)
    }

    func testNamesReplaceTheNumbersEverywhere() {
        var names = DuelNames()
        names.name(1, " 민준 ")
        names.name(2, "아주아주긴이름이에요")
        XCTAssertEqual(names[1], "민준")
        XCTAssertEqual(names[2], "아주아주긴이름이")
        XCTAssertEqual(DuelNames(typed: ["  "])[1], "1번")
        names.name(2, "서연")
        var duel = Duel(song: Song.library[0], difficulty: .normal, names: names)
        XCTAssertEqual(duel.introText, "민준 차례 · 보통")
        duel.add(result(3))
        XCTAssertEqual(duel.outcomeText, "이제 서연 차례예요")
        XCTAssertEqual(duel.target?.rival, "민준")
        duel.add(result(5))
        XCTAssertEqual(duel.outcomeText, "서연 승리!")
        duel = duel.rematch()
        duel.add(result(6))
        duel.add(result(1))
        XCTAssertEqual(duel.seriesText, "민준 0승 · 서연 2승")
        XCTAssertEqual(duel.outcomeText, "서연 최종 승리!")
    }

    func testAFinishedDuelCanBeShared() {
        var duel = Duel(song: Song.library[0], difficulty: .normal, names: DuelNames(typed: ["민준", "서연"]))
        duel.add(result(3))
        XCTAssertNil(duel.shareText)
        duel.add(result(5))
        let scores = [3, 5].map { result($0).board.score.formatted() }
        XCTAssertEqual(
            duel.shareText,
            "Rhythm Dodge 둘이서 겨루기 · 네온 런 보통\n민준 \(scores[0]) : \(scores[1]) 서연\n서연 승리!"
        )
        duel = duel.rematch()
        duel.add(result(6))
        duel.add(result(1))
        XCTAssertEqual(duel.shareText?.hasSuffix("서연 최종 승리!\n민준 0승 · 서연 2승"), true)
    }

    func testNamesAreKeptForTheNextDuel() throws {
        let name = "duel-names-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        func makeFlow() -> AppFlow {
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults),
                selectionStore: SelectionStore(defaults: defaults)
            )
        }
        let flow = makeFlow()
        flow.nameDuelist(1, "민준")
        XCTAssertEqual(flow.duelNames, DuelNames())
        flow.startDuel()
        flow.finish(cleared: true)
        flow.nameDuelist(1, "민준")
        guard case .duel(let duel) = flow.screen else {
            return XCTFail("duel")
        }
        XCTAssertEqual(duel.names[1], "민준")
        XCTAssertEqual(duel.results.count, 1)
        let next = makeFlow()
        next.startDuel()
        guard case .playing(let session) = next.screen else {
            return XCTFail("playing")
        }
        XCTAssertEqual(session.intro?.detail, "민준 차례 · \(next.difficulty.title)")
    }

    func testBothPlayersGetTheSameNotesAndNothingIsRecorded() throws {
        let name = "duel-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.difficulty = .easy
        flow.settings.endsOnMistake = true

        func play() throws -> GameSession {
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            return session
        }
        func duel() throws -> Duel {
            guard case .duel(let duel) = flow.screen else {
                throw UnexpectedScreen()
            }
            return duel
        }

        flow.startDuel()
        let first = try play()
        XCTAssertNil(first.target)
        XCTAssertTrue(first.neverFails)
        XCTAssertFalse(first.rules.endsOnMistake)
        XCTAssertTrue(flow.isDueling)
        XCTAssertEqual(try duel().player, 2)

        flow.continueDuel(autoPlays: true)
        let second = try play()
        XCTAssertEqual(second.chart, first.chart)
        XCTAssertEqual(second.target, FriendTarget(score: first.board.score, rival: "1번"))
        XCTAssertEqual(try duel().winner, 2)

        XCTAssertEqual(flow.stats, PlayerStats())
        XCTAssertEqual(flow.progress.clears, 0)
        XCTAssertEqual(store.best(for: Song.library[0], difficulty: .easy), 0)

        flow.continueDuel()
        flow.restart()
        guard case .playing(let again) = flow.screen else {
            return XCTFail("playing")
        }
        XCTAssertEqual(again.intro?.detail, "2번 차례 · 쉬움")
        flow.leaveGame()
        guard case .select = flow.screen else {
            return XCTFail("select")
        }
    }
}

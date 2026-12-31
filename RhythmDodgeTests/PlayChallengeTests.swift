import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class PlayChallengeTests: XCTestCase {
    private func finished(with change: (inout GameSettings) -> Void) throws -> GameResult {
        let name = "challenge-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        change(&flow.settings)
        flow.difficulty = .easy
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    func testTheResultTellsHowTheSongWasPlayed() throws {
        XCTAssertEqual(try finished { _ in }.challenges, [])
        XCTAssertEqual(try finished { $0.hidesNotes = true }.challenges, [.hidden])
        let all = try finished {
            $0.hidesNotes = true
            $0.shufflesNotes = true
            $0.endsOnMistake = true
        }
        XCTAssertEqual(all.challenges, [.hidden, .shuffled, .oneMistake])
        XCTAssertTrue(all.shareText.contains("(쉬움 · 노트 숨기기 · 노트 섞기 · 한 번 틀리면 끝)"))
        XCTAssertTrue(all.cardDetail.hasSuffix("\n첫 판에 클리어 · 노트 숨기기 · 노트 섞기 · 한 번 틀리면 끝"))
    }

    func testStrictJudgementNarrowsBothWindows() throws {
        XCTAssertLessThan(JudgementWindow.strict.perfect, JudgementWindow.standard.perfect)
        XCTAssertLessThan(JudgementWindow.strict.good, JudgementWindow.standard.good)
        XCTAssertEqual(GameRules().window, .standard)
        XCTAssertEqual(GameRules(isStrict: true).window, .strict)
        XCTAssertEqual(JudgementWindow.strict.judgement(noteTime: 1, inputTime: 1.04), .good)
        XCTAssertEqual(JudgementWindow.strict.judgement(noteTime: 1, inputTime: 1.1), .miss)
        let strict = try finished { $0.judgesStrictly = true }
        XCTAssertEqual(strict.challenges, [.strict])
        XCTAssertEqual(strict.comboBadge, .allPerfect)
        XCTAssertFalse(strict.isUnranked)
    }

    func testTheStrictWindowReachesTheGame() throws {
        let name = "strict-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        for (isStrict, judgement) in [(false, Judgement.perfect), (true, .good)] {
            flow.settings.judgesStrictly = isStrict
            flow.start()
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            let note = try XCTUnwrap(session.chart.notes.first(where: \.kind.isHittable))
            _ = session.frame(at: 0)
            _ = session.tap(note.lane, at: note.time + 0.04)
            XCTAssertEqual(session.board.count(of: judgement), 1)
        }
        flow.startDuel()
        guard case .playing(let duel) = flow.screen else {
            throw UnexpectedScreen()
        }
        XCTAssertFalse(duel.rules.isStrict)
        flow.showSelection()
    }

    func testPracticeWithoutFailingHasNoChallenge() throws {
        let practice = try finished {
            $0.hidesNotes = true
            $0.neverFails = true
        }
        XCTAssertEqual(practice.challenges, [])
        XCTAssertTrue(practice.cardDetail.hasSuffix("\n실패 없이 하기"))
    }

    func testClearingWithAChallengeEarnsItsAchievement() throws {
        XCTAssertFalse(try finished { _ in }.newAchievements.contains(.hidden))
        XCTAssertTrue(try finished { $0.hidesNotes = true }.newAchievements.contains(.hidden))
        let practice = try finished {
            $0.hidesNotes = true
            $0.neverFails = true
        }
        XCTAssertFalse(practice.newAchievements.contains(.hidden))
    }

    func testOnlyClearedChallengesAreCounted() throws {
        var stats = PlayerStats()
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: false, board: ScoreBoard())
        result.challenges = [.hidden, .shuffled]
        stats.add(result, seconds: 10)
        XCTAssertEqual([stats.hiddenClears, stats.shuffledClears], [0, 0])
        result = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard())
        result.challenges = [.shuffled]
        for _ in 0..<12 {
            stats.add(result, seconds: 10)
        }
        XCTAssertEqual([stats.hiddenClears, stats.shuffledClears], [0, 12])
        XCTAssertEqual(Achievement.shuffled.count(in: stats, PlayerProgress()), 10)
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.shuffledClears, 12)
    }

    func testAnUnfinishedChallengeAlsoShowsHowFarItWent() {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        var result = GameResult(song: Song.library[0], difficulty: .hard, cleared: false, board: board, progress: 0.42)
        result.challenges = [.hidden]
        XCTAssertTrue(result.cardDetail.hasSuffix("\n노트 숨기기 · 곡의 42%까지"))
        XCTAssertNil(PlayChallenge.text(for: []))
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerLevelTests: XCTestCase {
    func testEachLevelNeedsMoreThanTheLast() {
        XCTAssertEqual([-5, 0, 99, 100, 299, 300, 600, 1_000].map { PlayerLevel(experience: $0).number }, [1, 1, 1, 2, 2, 3, 4, 5])
        let gaps = (1...40).map { PlayerLevel.threshold(of: $0 + 1) - PlayerLevel.threshold(of: $0) }
        XCTAssertEqual(gaps, gaps.sorted())
    }

    func testTheBarFillsUpToTheNextLevel() {
        let level = PlayerLevel(experience: 200)
        XCTAssertEqual(level.progress, 0.5)
        XCTAssertEqual(level.remaining, 100)
        XCTAssertEqual(level.text, "레벨 2 · 새내기")
        XCTAssertEqual(level.spokenText, "레벨 2 · 새내기, 다음 레벨까지 경험치 100")
        XCTAssertEqual(PlayerLevel(experience: 300).progress, 0)
    }

    func testTheTitleChangesWithTheLevel() {
        let titles = [1, 5, 10, 20, 30].map { PlayerLevel(experience: PlayerLevel.threshold(of: $0)).title }
        XCTAssertEqual(titles, ["새내기", "리듬 여행자", "박자 사냥꾼", "레인의 주인", "리듬 달인"])
    }

    func testTheGoalNamesTheNextTitle() {
        XCTAssertEqual(PlayerLevel(experience: 0).goalText, "다음 레벨까지 경험치 100 · 레벨 5에서 리듬 여행자")
        XCTAssertEqual(PlayerLevel(experience: 1_050).goalText, "다음 레벨까지 경험치 450 · 레벨 10에서 박자 사냥꾼")
        let top = PlayerLevel(experience: PlayerLevel.threshold(of: 30))
        XCTAssertEqual(top.goalText, "다음 레벨까지 경험치 3,000")
    }

    func testEveryPartOfTheStatsCounts() {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        board.recordCloseDodge()
        var stats = PlayerStats()
        XCTAssertEqual(PlayerLevel(stats: stats).experience, 0)
        stats.add(GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: board), seconds: 1)
        XCTAssertEqual(PlayerLevel(stats: stats).experience, 83)
        stats.addMissions(2)
        stats.addMissions(-1)
        XCTAssertEqual(stats.missions, 2)
        XCTAssertEqual(PlayerLevel(stats: stats).experience, 83 + 2 * PlayerLevel.missionReward)
        stats.addMissionDay()
        XCTAssertEqual(PlayerLevel(stats: stats).experience, 83 + 2 * PlayerLevel.missionReward + PlayerLevel.missionBonus)
    }

    func testAResultSaysWhenTheLevelGoesUp() throws {
        let name = "player-level-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        let day = Date(timeIntervalSince1970: 1_798_000_000)
        var experience = 0
        var levelUps = 0
        for _ in 0..<6 {
            let before = PlayerLevel(experience: experience).number
            flow.start()
            flow.finish(cleared: true, on: day)
            guard case .result(let result) = flow.screen else {
                return XCTFail("\(flow.screen)")
            }
            experience += 30 + PlayerLevel.missionReward * result.finishedMissions.count
            experience += result.finishesAllMissions ? PlayerLevel.missionBonus : 0
            experience += result.clearsPick ? DailyPick.reward : 0
            let after = PlayerLevel(experience: experience).number
            XCTAssertEqual(flow.level.experience, experience)
            XCTAssertEqual(result.newLevel?.number, after > before ? after : nil)
            levelUps += after > before ? 1 : 0
        }
        XCTAssertGreaterThan(levelUps, 0)
        XCTAssertEqual(PlayerStatsStore(defaults: defaults).load(), flow.stats)
    }
}

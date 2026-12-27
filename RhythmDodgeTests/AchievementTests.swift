import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class AchievementTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "achievements-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            )
        )
    }

    private func finishPerfectly(_ flow: AppFlow) throws -> GameResult {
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

    func testNothingIsEarnedAtFirst() {
        XCTAssertEqual(Achievement.earned(with: PlayerStats(), PlayerProgress()), [])
    }

    func testEveryRequirementNamesItsTarget() {
        for achievement in Achievement.allCases {
            XCTAssertTrue(achievement.requirement.contains("\(achievement.target)"), achievement.title)
        }
        XCTAssertEqual(Set(Achievement.allCases.map(\.title)).count, Achievement.allCases.count)
    }

    func testAnAchievementIsEarnedExactlyAtItsTarget() {
        XCTAssertFalse(Achievement.earned(with: PlayerStats(), PlayerProgress(bestStreak: 6)).contains(.streak))
        XCTAssertTrue(Achievement.earned(with: PlayerStats(), PlayerProgress(bestStreak: 7)).contains(.streak))
        XCTAssertEqual(Achievement.streak.count(in: PlayerStats(), PlayerProgress(bestStreak: 30)), 7)
        XCTAssertEqual(
            Achievement.earned(with: PlayerStats(), PlayerProgress(clears: 50, topRanks: 5)),
            [.firstClear, .regular, .topRanks]
        )
    }

    func testTheFirstPerfectClearEarnsAchievementsOnlyOnce() throws {
        try withFlow { flow in
            let first = try finishPerfectly(flow)
            XCTAssertTrue(first.newAchievements.contains(.firstClear))
            XCTAssertTrue(first.newAchievements.contains(.fullCombo))
            XCTAssertEqual(flow.achievements, first.newAchievements)
            let second = try finishPerfectly(flow)
            XCTAssertFalse(second.newAchievements.contains(.firstClear))
            XCTAssertFalse(second.newAchievements.contains(.fullCombo))
        }
    }

    func testPlayingWithoutFailingDoesNotEarnAClear() throws {
        try withFlow { flow in
            flow.settings.neverFails = true
            let result = try finishPerfectly(flow)
            XCTAssertFalse(result.newAchievements.contains(.firstClear))
            XCTAssertFalse(result.newAchievements.contains(.fullCombo))
        }
    }

    func testAHundredComboIsPossible() {
        let longest = Song.library.map { song in
            Chart(song: song, difficulty: .hard).notes.filter(\.kind.isHittable).count
        }.max() ?? 0
        XCTAssertGreaterThanOrEqual(longest, Achievement.combo.target)
    }

    func testTheRewardTextStaysOnOneLine() {
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard())
        XCTAssertNil(result.rewardText)
        result.newAchievements = [.streak]
        XCTAssertEqual(result.rewardText, "새 업적: 일주일 개근")
        XCTAssertTrue(result.deservesCelebration)
        result.unlockedSkins = [.diamond, .bolt]
        result.newAchievements = [.firstClear, .fullCombo]
        XCTAssertEqual(result.rewardText, "새 업적 2개 · 새 모양: 다이아, 번개")
    }
}

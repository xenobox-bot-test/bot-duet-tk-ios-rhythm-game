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

    func testTheNearestAchievementsComeFirstAndEarnedOnesLast() throws {
        let empty = Achievement.nearestFirst(with: PlayerStats(), PlayerProgress())
        XCTAssertEqual(empty, Achievement.allCases)
        let progress = PlayerProgress(clears: 20, topRanks: 4, bestStreak: 1)
        let shown = Achievement.nearestFirst(with: PlayerStats(), progress)
        XCTAssertEqual(Set(shown), Set(Achievement.allCases))
        XCTAssertEqual(shown.count, Achievement.allCases.count)
        XCTAssertEqual(Array(shown.prefix(3)), [.topRanks, .regular, .streak])
        XCTAssertEqual(shown.last, .firstClear)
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

    private func closest(from old: PlayerProgress, to new: PlayerProgress) -> AchievementProgress? {
        Achievement.closest(before: (PlayerStats(), old), after: (PlayerStats(), new))
    }

    func testTheClosestAchievementIsOneThatMovedAndIsNearlyDone() {
        XCTAssertNil(closest(from: PlayerProgress(clears: 33), to: PlayerProgress(clears: 34)))
        XCTAssertEqual(
            closest(from: PlayerProgress(clears: 34), to: PlayerProgress(clears: 35)),
            AchievementProgress(achievement: .regular, count: 35)
        )
        XCTAssertNil(closest(from: PlayerProgress(clears: 35), to: PlayerProgress(clears: 35)))
        XCTAssertNil(closest(from: PlayerProgress(clears: 49), to: PlayerProgress(clears: 50)))
        XCTAssertEqual(
            closest(from: PlayerProgress(clears: 35, topRanks: 3), to: PlayerProgress(clears: 36, topRanks: 4)),
            AchievementProgress(achievement: .topRanks, count: 4)
        )
        XCTAssertEqual(
            AchievementProgress(achievement: .regular, count: 47).text,
            "단골손님 47/50 · 곡 50번 클리어"
        )
    }

    func testTheResultNamesTheClosestAchievement() throws {
        try withFlow { flow in
            var closest: [AchievementProgress] = []
            for _ in 0..<4 {
                if let close = try finishPerfectly(flow).closeAchievement {
                    closest.append(close)
                }
            }
            XCTAssertEqual(closest.last, AchievementProgress(achievement: .topRanks, count: 4))
        }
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

    func testALongPerfectStreakEarnsItsOwnAchievement() {
        for (length, isEarned) in [(39, false), (40, true)] {
            var board = ScoreBoard()
            for _ in 0..<length {
                board.record(.perfect)
            }
            var stats = PlayerStats()
            stats.add(GameResult(song: Song.library[0], difficulty: .easy, cleared: false, board: board), seconds: 10)
            XCTAssertEqual(Achievement.earned(with: stats, PlayerProgress()).contains(.perfectStreak), isEarned)
        }
    }

    func testTenFullMissionDaysAndFiveStrictClearsAreRewarded() {
        var stats = PlayerStats()
        (0..<9).forEach { _ in stats.addMissionDay() }
        XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.missionDays))
        stats.addMissionDay()
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.missionDays))
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard())
        result.challenges = [.strict]
        (0..<4).forEach { _ in stats.add(result, seconds: 1) }
        XCTAssertFalse(Achievement.earned(with: stats, PlayerProgress()).contains(.strict))
        stats.add(result, seconds: 1)
        XCTAssertTrue(Achievement.earned(with: stats, PlayerProgress()).contains(.strict))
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

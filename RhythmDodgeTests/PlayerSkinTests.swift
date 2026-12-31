import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class PlayerSkinTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, UserDefaults) throws -> Void) throws {
        let name = "skins-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(makeFlow(defaults), defaults)
    }

    private func makeFlow(_ defaults: UserDefaults) -> AppFlow {
        AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults)
        )
    }

    private func finishPerfectly(_ flow: AppFlow) throws -> GameResult {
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

    func testOnlyTheArrowIsAvailableAtFirst() throws {
        try withFlow { flow, _ in
            XCTAssertEqual(PlayerSkin.allCases.filter { $0.isUnlocked(by: flow.progress) }, [.arrow])
            flow.choose(.star)
            XCTAssertEqual(flow.skin, .arrow)
        }
    }

    func testAPerfectClearUnlocksSkinsOnceAndTheChoiceIsKept() throws {
        try withFlow { flow, defaults in
            XCTAssertTrue(flow.isNewcomer)
            flow.start(autoPlays: true)
            XCTAssertEqual(try finishPerfectly(flow).unlockedSkins, [.diamond, .bolt])
            XCTAssertFalse(flow.isNewcomer)
            flow.start(autoPlays: true)
            XCTAssertEqual(try finishPerfectly(flow).unlockedSkins, [])
            flow.choose(.bolt)
            XCTAssertEqual(makeFlow(defaults).skin, .bolt)
            XCTAssertEqual(makeFlow(defaults).progress.clears, 2)
        }
    }

    func testThreeDailyClearsInARowUnlockTheStar() throws {
        try withFlow { flow, _ in
            let calendar = DailyChallenge.calendar
            let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 12)))
            var unlocked: [[PlayerSkin]] = []
            for offset in 0..<3 {
                let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: start))
                flow.startDaily(on: day, autoPlays: true)
                unlocked.append(try finishPerfectly(flow).unlockedSkins)
            }
            XCTAssertEqual(unlocked, [[.diamond, .bolt], [], [.star]])
        }
    }

    func testFailedGamesDoNotCount() throws {
        try withFlow { flow, _ in
            flow.start()
            flow.finish(cleared: false)
            XCTAssertEqual(flow.progress, PlayerProgress())
            XCTAssertTrue(flow.isNewcomer)
        }
    }

    func testLockedSkinsShowHowCloseTheyAre() {
        let progress = PlayerProgress(clears: 12, topRanks: 10, bestStreak: 5)
        XCTAssertEqual(PlayerSkin.heart.count(in: progress), 12)
        XCTAssertFalse(PlayerSkin.heart.isUnlocked(by: progress))
        XCTAssertTrue(PlayerSkin.crown.isUnlocked(by: progress))
        XCTAssertEqual(PlayerSkin.star.count(in: progress), 3)
        XCTAssertTrue(PlayerSkin.heart.isUnlocked(by: PlayerProgress(clears: 20)))
        for skin in PlayerSkin.allCases where skin != .arrow {
            XCTAssertTrue(skin.requirement.contains("\(skin.target)"), skin.title)
            XCTAssertFalse(skin.isUnlocked(by: PlayerProgress()), skin.title)
        }
    }

    func testTheMoonAndTheCatTakeLongerThanTheStarAndTheHeart() {
        let week = PlayerProgress(bestStreak: 7)
        XCTAssertTrue(PlayerSkin.moon.isUnlocked(by: week))
        XCTAssertFalse(PlayerSkin.moon.isUnlocked(by: PlayerProgress(bestStreak: 6)))
        XCTAssertTrue(PlayerSkin.cat.isUnlocked(by: PlayerProgress(clears: 50)))
        XCTAssertFalse(PlayerSkin.cat.isUnlocked(by: PlayerProgress(clears: 49)))
        XCTAssertFalse(PlayerSkin.moon.path.contains(CGPoint(x: 10, y: 0)))
        XCTAssertTrue(PlayerSkin.moon.path.contains(CGPoint(x: -10, y: 0)))
        XCTAssertTrue(PlayerSkin.cat.path.contains(.zero))
    }

    func testTheRocketAndTheFishTakeTheLongest() {
        XCTAssertTrue(PlayerSkin.rocket.isUnlocked(by: PlayerProgress(topRanks: 30)))
        XCTAssertFalse(PlayerSkin.rocket.isUnlocked(by: PlayerProgress(clears: 99, topRanks: 29)))
        XCTAssertTrue(PlayerSkin.fish.isUnlocked(by: PlayerProgress(bestStreak: 14)))
        XCTAssertFalse(PlayerSkin.fish.isUnlocked(by: PlayerProgress(bestStreak: 13)))
        XCTAssertTrue(PlayerSkin.rocket.path.contains(.zero))
        XCTAssertTrue(PlayerSkin.fish.path.contains(.zero))
        XCTAssertFalse(PlayerSkin.fish.path.contains(CGPoint(x: 0, y: -22)))
    }

    func testTheButterflyAndTheSnowmanWaitForTheMostDevoted() {
        XCTAssertTrue(PlayerSkin.butterfly.isUnlocked(by: PlayerProgress(clears: 100)))
        XCTAssertFalse(PlayerSkin.butterfly.isUnlocked(by: PlayerProgress(clears: 99, topRanks: 60)))
        XCTAssertTrue(PlayerSkin.snowman.isUnlocked(by: PlayerProgress(topRanks: 60)))
        XCTAssertFalse(PlayerSkin.snowman.isUnlocked(by: PlayerProgress(topRanks: 59)))
        XCTAssertTrue(PlayerSkin.butterfly.path.contains(.zero))
        XCTAssertFalse(PlayerSkin.butterfly.path.contains(CGPoint(x: 20, y: 0)))
        XCTAssertTrue(PlayerSkin.snowman.path.contains(CGPoint(x: 0, y: 12)))
        XCTAssertTrue(PlayerSkin.snowman.path.contains(CGPoint(x: 0, y: -9)))
        XCTAssertFalse(PlayerSkin.snowman.path.contains(CGPoint(x: 10, y: 5)))
    }

    func testTheRabbitAndTheCloudComeLast() {
        XCTAssertTrue(PlayerSkin.rabbit.isUnlocked(by: PlayerProgress(bestStreak: 21)))
        XCTAssertFalse(PlayerSkin.rabbit.isUnlocked(by: PlayerProgress(bestStreak: 20)))
        XCTAssertTrue(PlayerSkin.cloud.isUnlocked(by: PlayerProgress(clears: 150)))
        XCTAssertFalse(PlayerSkin.cloud.isUnlocked(by: PlayerProgress(clears: 149)))
        XCTAssertTrue(PlayerSkin.rabbit.path.contains(.zero))
        XCTAssertTrue(PlayerSkin.rabbit.path.contains(CGPoint(x: 9, y: 18)))
        XCTAssertFalse(PlayerSkin.rabbit.path.contains(CGPoint(x: 0, y: 14)))
        XCTAssertTrue(PlayerSkin.cloud.path.contains(.zero))
        XCTAssertFalse(PlayerSkin.cloud.path.contains(CGPoint(x: -18, y: 12)))
    }

    func testEverySkinFitsInsideTheShield() {
        for skin in PlayerSkin.allCases {
            let bounds = skin.path.boundingBoxOfPath
            XCTAssertFalse(bounds.isEmpty, skin.title)
            XCTAssertTrue(CGRect(x: -26, y: -26, width: 52, height: 52).contains(bounds), skin.title)
        }
    }
}

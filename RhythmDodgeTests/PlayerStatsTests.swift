import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerStatsTests: XCTestCase {
    private func result(_ perfects: Int, misses: Int = 0, cleared: Bool = true) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        board.recordCloseDodge()
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testEveryFinishedGameAddsUp() {
        var stats = PlayerStats()
        XCTAssertEqual(stats.clearRate, 0)
        stats.add(result(12), seconds: 50)
        stats.add(result(5, misses: 1), seconds: 50)
        stats.add(result(3, misses: 2, cleared: false), seconds: 25)
        stats.add(result(0, misses: 1, cleared: false), seconds: -5)
        XCTAssertEqual(stats.plays, 4)
        XCTAssertEqual(stats.clears, 2)
        XCTAssertEqual(stats.clearRate, 0.5)
        XCTAssertEqual(stats.fullCombos, 1)
        XCTAssertEqual(stats.perfects, 20)
        XCTAssertEqual(stats.bestCombo, 12)
        XCTAssertEqual(stats.closeDodges, 4)
        XCTAssertEqual(stats.seconds, 125)
        XCTAssertEqual(stats.timeText, "2분")
    }

    func testTheAccuracyTrendKeepsTheLatestGames() {
        var stats = PlayerStats()
        XCTAssertEqual(stats.accuracyTrend, [])
        stats.add(result(0, misses: 1, cleared: false), seconds: 1)
        XCTAssertEqual(stats.accuracyTrend, [0])
        (0..<PlayerStats.trendLimit - 1).forEach { _ in stats.add(result(1, misses: 1), seconds: 1) }
        XCTAssertEqual(stats.accuracyTrend.count, PlayerStats.trendLimit)
        XCTAssertEqual(stats.accuracyTrend.first, 0)
        stats.add(result(4), seconds: 1)
        XCTAssertEqual(stats.accuracyTrend.count, PlayerStats.trendLimit)
        XCTAssertEqual(stats.accuracyTrend.first, 0.5)
        XCTAssertEqual(stats.accuracyTrend.last, 1)
    }

    func testStatsSavedBeforeTheTrendAreStillRead() throws {
        let saved = #"{"plays":7,"clears":3,"fullCombos":1,"perfects":90,"bestCombo":40,"closeDodges":2,"seconds":300}"#
        let stats = try JSONDecoder().decode(PlayerStats.self, from: Data(saved.utf8))
        XCTAssertEqual(stats.plays, 7)
        XCTAssertEqual(stats.bestCombo, 40)
        XCTAssertEqual(stats.fevers, 0)
        XCTAssertEqual(stats.courseClears, 0)
        XCTAssertEqual(stats.accuracyTrend, [])
    }

    func testFeversAndCoursesAreCountedAndSaved() throws {
        var stats = PlayerStats()
        stats.add(result(20), seconds: 1)
        stats.add(result(20), seconds: 1)
        stats.addCourseClear()
        XCTAssertEqual(stats.fevers, 2)
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved, stats)
        XCTAssertEqual(saved.courseClears, 1)
    }

    func testLongPlayIsShownInHours() {
        var stats = PlayerStats()
        stats.add(result(1), seconds: 3_600 + 5 * 60)
        XCTAssertEqual(stats.timeText, "1시간 5분")
    }

    func testPlayingWithoutFailingIsNotAClear() {
        var unranked = result(4)
        unranked.isUnranked = true
        var stats = PlayerStats()
        stats.add(unranked, seconds: 10)
        XCTAssertEqual(stats.plays, 1)
        XCTAssertEqual(stats.perfects, 4)
        XCTAssertEqual(stats.clears, 0)
        XCTAssertEqual(stats.fullCombos, 0)
    }

    func testStatsAreKeptAfterRelaunch() throws {
        let name = "player-stats-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = PlayerStatsStore(defaults: defaults)
        XCTAssertEqual(store.load(), PlayerStats())
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults), statsStore: store)
        flow.start()
        flow.showSelection()
        XCTAssertEqual(flow.stats.plays, 0)
        for neverFails in [false, true] {
            flow.settings.neverFails = neverFails
            flow.start(autoPlays: true)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
        }
        XCTAssertEqual(flow.stats.plays, 2)
        XCTAssertEqual(flow.stats.clears, 1)
        XCTAssertGreaterThan(flow.stats.perfects, 0)
        XCTAssertGreaterThan(flow.stats.seconds, 0)
        XCTAssertEqual(store.load(), flow.stats)
    }
}

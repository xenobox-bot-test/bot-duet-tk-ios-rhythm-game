import XCTest
@testable import RhythmDodge

@MainActor
final class DailyPickTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func pick(day: Int) -> DailyPick {
        DailyPick(date: Date(timeIntervalSince1970: Double(day) * 86_400 + 43_200), calendar: calendar)
    }

    private func result(of song: Song, cleared: Bool = true) -> GameResult {
        GameResult(song: song, difficulty: .easy, cleared: cleared, board: ScoreBoard())
    }

    func testThePickIsTheSameAllDayAndChangesOverTime() {
        XCTAssertEqual(pick(day: 20_000), pick(day: 20_000))
        XCTAssertGreaterThan(Set((20_000..<20_060).map { pick(day: $0).song.id }).count, 8)
    }

    func testThePickIsRewardedOnceADay() throws {
        let today = pick(day: 20_000)
        let other = try XCTUnwrap(Song.library.first { $0.id != today.song.id })
        var stats = PlayerStats()
        XCTAssertFalse(stats.addPick(today, clearedBy: result(of: other)))
        XCTAssertFalse(stats.addPick(today, clearedBy: result(of: today.song, cleared: false)))
        var unranked = result(of: today.song)
        unranked.isUnranked = true
        XCTAssertFalse(stats.addPick(today, clearedBy: unranked))
        XCTAssertFalse(stats.hasCleared(today))
        XCTAssertTrue(stats.addPick(today, clearedBy: result(of: today.song)))
        XCTAssertFalse(stats.addPick(today, clearedBy: result(of: today.song)))
        XCTAssertTrue(stats.hasCleared(today))
        XCTAssertEqual(PlayerLevel(stats: stats).experience, DailyPick.reward)
        let tomorrow = pick(day: 20_001)
        XCTAssertFalse(stats.hasCleared(tomorrow))
        XCTAssertTrue(stats.addPick(tomorrow, clearedBy: result(of: tomorrow.song)))
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.picks, 2)
    }

    func testTheWidgetShowsTheSameSong() {
        let date = Date(timeIntervalSince1970: 1_798_000_000)
        let glance = PickGlance(date: date, calendar: calendar)
        let song = DailyPick(date: date, calendar: calendar).song
        XCTAssertEqual(glance.title, song.title)
        XCTAssertEqual(glance.tempo, song.tempoText)
        XCTAssertEqual(GameShortcut(link: .pick), .pick)
    }

    func testAFasterVersionCountsToo() throws {
        let today = pick(day: 20_000)
        let turbo = try XCTUnwrap(today.song.turbo)
        XCTAssertTrue(today.isCleared(by: result(of: turbo)))
    }

    func testTheFlowMarksAndRewardsThePick() throws {
        let name = "pick-\(UUID().uuidString)"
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
        let day = Date(timeIntervalSince1970: 1_798_000_000)
        let song = DailyPick(date: day).song
        XCTAssertEqual(Song.library.filter { flow.isPick($0, on: day) }, [song])
        flow.select(song)
        flow.start()
        flow.finish(cleared: true, on: day)
        guard case .result(let result) = flow.screen else {
            return XCTFail("expected a result")
        }
        XCTAssertTrue(result.clearsPick)
        XCTAssertFalse(flow.isPick(song, on: day))
    }
}

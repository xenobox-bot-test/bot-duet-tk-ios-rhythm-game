import XCTest
@testable import RhythmDodge

@MainActor
final class DailyMissionTests: XCTestCase {
    private let day = Date(timeIntervalSince1970: 1_798_300_800)

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "missions-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func game(closeDodges: Int = 0) -> GameResult {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<closeDodges).forEach { _ in board.recordCloseDodge() }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
    }

    func testEachDayHasThreeDifferentMissionsThatStayTheSame() {
        var sets: Set<[DailyMission]> = []
        for day in 20_261_201...20_261_231 {
            let missions = DailyMission.missions(on: day)
            XCTAssertEqual(missions, DailyMission.missions(on: day))
            XCTAssertEqual(Set(missions.map(\.kind)).count, DailyMission.dailyCount)
            XCTAssertTrue(missions.allSatisfy { $0.kind.targets.contains($0.target) })
            sets.insert(missions)
        }
        XCTAssertGreaterThan(sets.count, 5)
    }

    func testOnlyGamesSinceTheStartOfTheDayCount() throws {
        try withDefaults { defaults in
            let store = DailyMissionStore(defaults: defaults)
            var stats = PlayerStats()
            (0..<30).forEach { _ in stats.add(game(closeDodges: 3), seconds: 1) }
            XCTAssertTrue(store.statuses(on: day, with: stats).allSatisfy { $0.count == 0 })
            store.begin(on: day, with: stats)
            stats.add(game(closeDodges: 1), seconds: 1)
            store.begin(on: day, with: stats)
            XCTAssertTrue(store.statuses(on: day, with: stats).allSatisfy { $0.count > 0 })
            (0..<30).forEach { _ in stats.add(game(closeDodges: 3), seconds: 1) }
            let statuses = store.statuses(on: day, with: stats)
            XCTAssertTrue(statuses.allSatisfy { $0.isDone && $0.count == $0.mission.target })
            XCTAssertEqual(MissionStatus.progressText(for: statuses), "오늘의 미션을 모두 끝냈어요!")
            let tomorrow = store.statuses(on: day.addingTimeInterval(86_400), with: stats)
            XCTAssertTrue(tomorrow.allSatisfy { $0.count == 0 })
            XCTAssertEqual(MissionStatus.progressText(for: tomorrow), "오늘의 미션 0/3")
        }
    }

    func testAFinishedMissionIsReportedOnce() throws {
        try withDefaults { defaults in
            let flow = AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            )
            var finished: [DailyMission] = []
            for index in 0..<8 {
                flow.start(autoPlays: true)
                guard case .playing(let session) = flow.screen else {
                    return XCTFail("playing")
                }
                _ = session.frame(at: 0)
                _ = session.frame(at: session.chart.duration)
                flow.finish(cleared: true, on: day)
                guard case .result(let result) = flow.screen else {
                    return XCTFail("result")
                }
                XCTAssertEqual(
                    result.rewardText?.contains("미션 \(result.finishedMissions.count)개 완료") ?? false,
                    !result.finishedMissions.isEmpty
                )
                XCTAssertEqual(result.place, index < RankedRun.limit ? index + 1 : nil)
                XCTAssertEqual(result.topRuns.count, min(index + 1, RankedRun.limit))
                finished += result.finishedMissions
            }
            XCTAssertEqual(Set(finished).count, finished.count)
            XCTAssertEqual(Set(finished), Set(flow.missions(on: day).filter(\.isDone).map(\.mission)))
            XCTAssertFalse(finished.isEmpty)
            XCTAssertEqual(flow.stats.missions, finished.count)
        }
    }
}

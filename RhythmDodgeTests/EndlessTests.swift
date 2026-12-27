import XCTest
@testable import RhythmDodge

@MainActor
final class EndlessTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "endless-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            ),
            store
        )
    }

    func testTheChartGetsBusierAndNeverOverlaps() {
        for seed: UInt64 in [1, 2, 3] {
            let song = Endless.song(seed: seed)
            let chart = Endless.chart(for: song)
            XCTAssertEqual(chart, Endless.chart(for: song))
            XCTAssertEqual(chart.notes.map(\.id), Array(chart.notes.indices))
            XCTAssertGreaterThanOrEqual(chart.notes[0].time, chart.approachTime)
            XCTAssertGreaterThan(chart.duration, 420)
            let early = chart.notes.filter { $0.time < 24 }.count
            let late = chart.notes.filter { (200..<224).contains($0.time) }.count
            XCTAssertGreaterThan(late, early * 2)
            for hold in chart.notes.filter(\.isHold) {
                let next = chart.notes.first { $0.time > hold.time }
                XCTAssertGreaterThan(next?.time ?? chart.duration, hold.endTime)
            }
        }
        XCTAssertNotEqual(Endless.chart(for: Endless.song(seed: 1)), Endless.chart(for: Endless.song(seed: 2)))
    }

    func testAutoPlayReachesTheEnd() {
        let chart = Endless.chart(for: Endless.song(seed: 5))
        var engine = GameEngine(chart: chart)
        for move in AutoPlayer(chart: chart).moves {
            _ = engine.tap(move.lane, at: move.time)
        }
        _ = engine.advance(to: chart.duration)
        XCTAssertEqual(engine.phase, .cleared)
        XCTAssertEqual(engine.board.obstacleHits, 0)
        XCTAssertEqual(engine.board.count(of: .miss), 0)
    }

    func testOnlyALongerRunIsANewRecord() throws {
        try withFlow { flow, store in
            XCTAssertNil(flow.bestEndlessText)
            var records: [Bool] = []
            var places: [Int?] = []
            var top: [Int] = []
            for seconds in [83.0, 20, 125] {
                flow.startEndless(seed: 9, autoPlays: true)
                guard case .playing(let session) = flow.screen else {
                    return XCTFail("playing")
                }
                _ = session.frame(at: 0)
                _ = session.frame(at: seconds)
                flow.finish(cleared: false)
                guard case .result(let result) = flow.screen else {
                    return XCTFail("result")
                }
                XCTAssertEqual(result.survivedSeconds, Int(seconds))
                XCTAssertNil(result.reachedPercent)
                XCTAssertNil(result.sectionStart)
                XCTAssertNil(result.suggestedDifficulty)
                places.append(result.place)
                top = result.topRuns.map(\.score)
                records.append(result.isNewRecord)
            }
            XCTAssertEqual(records, [true, false, true])
            XCTAssertEqual(places, [1, 2, 1])
            XCTAssertEqual(top, [125, 83, 20])
            XCTAssertEqual(store.topEndlessRuns.map(\.rank), ["B", "B", "C"])
            XCTAssertEqual(store.bestEndlessSeconds, 125)
            XCTAssertEqual(flow.bestEndlessText, "2:05")
            XCTAssertEqual(flow.stats.plays, 3)
            XCTAssertEqual(flow.stats.clears, 0)
            XCTAssertEqual(flow.stats.longestEndless, 125)
            XCTAssertTrue(flow.achievements.contains(.endless))
            XCTAssertFalse(flow.achievements.contains(.endurance))
        }
    }

    func testAnOlderBestTimeStaysOnTheList() throws {
        try withFlow { _, store in
            XCTAssertEqual(store.topEndlessRuns, [])
            XCTAssertTrue(store.recordEndless(seconds: 90))
            XCTAssertEqual(store.topEndlessRuns, [RankedRun(score: 90, rank: "B", date: nil)])
            XCTAssertEqual(store.addEndlessRun(seconds: 60, on: .now), 2)
            XCTAssertEqual(store.topEndlessRuns.map(\.score), [90, 60])
            for seconds in [61, 62, 63] {
                _ = store.addEndlessRun(seconds: seconds, on: .now)
            }
            XCTAssertNil(store.addEndlessRun(seconds: 5, on: .now))
            XCTAssertEqual(store.topEndlessRuns.map(\.score), [90, 63, 62, 61, 60])
        }
    }

    func testTheResultTellsTheTime() {
        var result = GameResult(
            song: Endless.song(seed: 1),
            difficulty: .master,
            cleared: false,
            board: ScoreBoard()
        )
        result.survivedSeconds = 83
        result.bestSeconds = 125
        XCTAssertEqual(result.outcomeText, "1:23 버텼어요")
        XCTAssertEqual(result.subtitle, "끝없는 도전")
        XCTAssertEqual(result.recordText, "최고 기록 2:05")
        XCTAssertEqual(result.rank, .b)
        XCTAssertTrue(result.shareText.contains("끝없는 도전 1:23 버텼어요"))
        XCTAssertTrue(result.cardDetail.hasPrefix("1:23 버텼어요"))
        result.isNewRecord = true
        XCTAssertEqual(result.recordText, "신기록!")
    }

    func testPausingShowsTheTime() {
        let song = Endless.song(seed: 1)
        let session = GameSession(chart: Endless.chart(for: song), autoPlays: true, endlessBest: 0)
        _ = session.frame(at: 0)
        _ = session.frame(at: 65)
        XCTAssertTrue(session.statusText.hasPrefix("1:05 · "))
        XCTAssertEqual(session.survivalText, "1:05 · 어려움")
        XCTAssertNil(GameSession(chart: Endless.chart(for: song)).survivalText)
    }

    func testTheStatusComparesWithTheBestTime() {
        XCTAssertEqual(Endless.statusText(seconds: 5, best: 0), "0:05 · 쉬움")
        XCTAssertEqual(Endless.statusText(seconds: 40, best: 83), "0:40 · 보통 · 최고 1:23")
        XCTAssertEqual(Endless.statusText(seconds: 83, best: 83), "1:23 · 어려움 · 최고 1:23")
        XCTAssertEqual(Endless.statusText(seconds: 130, best: 83), "2:10 · 마스터 · 신기록!")
        XCTAssertEqual(Endless.difficulty(at: 10_000), .master)
    }

    func testTheSceneAnnouncesEachStage() {
        let chart = Endless.chart(for: Endless.song(seed: 1))
        let session = GameSession(chart: chart, autoPlays: true, endlessBest: 0)
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(110)
        XCTAssertNil(scene.shownStageBanner)
        scene.update(130)
        XCTAssertEqual(scene.shownStageBanner, "보통!")
    }
}

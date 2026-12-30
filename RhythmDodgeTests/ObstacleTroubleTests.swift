import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class ObstacleTroubleTests: XCTestCase {
    private func board(_ hits: [NoteGuide: Int]) -> ScoreBoard {
        var board = ScoreBoard()
        for (guide, count) in hits {
            (0..<count).forEach { _ in board.recordObstacleHit(guide) }
        }
        return board
    }

    func testTheGameRemembersWhatWasHit() {
        let notes = [
            Note(id: 0, kind: .obstacle, lane: .center, time: 1),
            Note(id: 1, kind: .obstacle, lane: .center, time: 2, hold: 0.5),
            Note(id: 2, kind: .obstacle, lane: .center, time: 4, origin: .left),
            Note(id: 3, kind: .obstacle, lane: .left, time: 6),
            Note(id: 4, kind: .obstacle, lane: .center, time: 6)
        ]
        var engine = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 8))
        _ = engine.advance(to: 8)
        XCTAssertEqual(engine.board.obstacleHits, 4)
        XCTAssertEqual(engine.board.obstacleHitsByGuide, [.wall: 1, .longWall: 1, .slide: 1, .doubleWall: 1])
    }

    func testABlockedObstacleIsNotCounted() {
        let notes = [
            Note(id: 0, kind: .shield, lane: .center, time: 1),
            Note(id: 1, kind: .obstacle, lane: .center, time: 2, hold: 0.5)
        ]
        var engine = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 4))
        _ = engine.tap(.center, at: 1)
        _ = engine.advance(to: 4)
        XCTAssertEqual(engine.board.blockedObstacles, 1)
        XCTAssertTrue(engine.board.obstacleHitsByGuide.isEmpty)
        XCTAssertNil(engine.board.obstacleHitsText)
    }

    func testTheMostHitSpecialObstacleIsSuggested() {
        let trouble = board([.wall: 5, .slide: 2, .longWall: 3]).hardestObstacle
        XCTAssertEqual(trouble, ObstacleTrouble(guide: .longWall, hits: 3))
        XCTAssertEqual(trouble?.practiceTitle, "긴 장애물 피하기 연습 · 3번 부딪힘")
        XCTAssertNil(board([.wall: 5]).hardestObstacle)
        XCTAssertNil(board([.wall: 2, .slide: 1]).hardestObstacle)
    }

    func testTheDetailsListTheMostHitFirst() {
        XCTAssertEqual(
            board([.wall: 1, .doubleWall: 3]).obstacleHitsText,
            "부딪힌 것: 두 레인을 막는 장애물 3번, 장애물 1번"
        )
    }

    func testHitsAddUpOverEveryPlayAndAreKept() throws {
        var stats = PlayerStats()
        XCTAssertTrue(stats.obstacleTroubles.isEmpty)
        for hits in [[NoteGuide.wall: 1, .slide: 2], [.slide: 1, .longWall: 2]] {
            stats.add(
                GameResult(song: Song.library[0], difficulty: .hard, cleared: true, board: board(hits)),
                seconds: 60
            )
        }
        let expected = [
            ObstacleTrouble(guide: .slide, hits: 3),
            ObstacleTrouble(guide: .longWall, hits: 2),
            ObstacleTrouble(guide: .wall, hits: 1)
        ]
        XCTAssertEqual(stats.obstacleTroubles, expected)
        let copy = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(copy.obstacleTroubles, expected)
    }

    func testSectionPracticeDoesNotSuggestIt() {
        var result = GameResult(song: Song.library[0], difficulty: .hard, cleared: true, board: board([.slide: 2]))
        XCTAssertEqual(result.practiceObstacle?.guide, .slide)
        result.isSection = true
        XCTAssertNil(result.practiceObstacle)
    }

    func testThePracticeLeadsBackToTheSameSong() throws {
        let name = "trouble-\(UUID().uuidString)"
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
        func session() throws -> GameSession {
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            return session
        }

        let song = try XCTUnwrap(Song.library.first { song in
            var engine = GameEngine(chart: Chart(song: song, difficulty: .master), neverFails: true)
            _ = engine.advance(to: engine.chart.duration)
            return engine.board.hardestObstacle != nil
        })
        flow.settings.neverFails = true
        flow.difficulty = .master
        flow.select(song)
        flow.start()
        let first = try session()
        _ = first.frame(at: 0)
        _ = first.frame(at: first.chart.duration)
        flow.finish(cleared: true)
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        let trouble = try XCTUnwrap(result.practiceObstacle)

        flow.practiceHardestObstacle(autoPlays: true)
        guard case .practice(let practice) = flow.screen else {
            throw UnexpectedScreen()
        }
        XCTAssertEqual(practice.guide, trouble.guide)
        XCTAssertEqual(practice.returnsTo, song)
        _ = practice.session.frame(at: 0)
        _ = practice.session.frame(at: practice.session.chart.duration)
        practice.finishStage()
        XCTAssertEqual(practice.status, .completed)

        flow.restart()
        XCTAssertEqual(try session().chart, first.chart)
    }

    func testPracticeFromTheGuideDoesNotLeadToASong() {
        let practice = Practice(guide: .slide) { GameSession(chart: $0) }
        XCTAssertNil(practice.returnsTo)
    }
}

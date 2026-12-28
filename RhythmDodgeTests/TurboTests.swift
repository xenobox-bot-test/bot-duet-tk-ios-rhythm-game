import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class TurboTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "turbo-\(UUID().uuidString)"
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

    private func finish(_ flow: AppFlow) throws -> GameResult {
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

    func testEverySongIsFasterButNeverTooFast() throws {
        for song in Song.library {
            let turbo = try XCTUnwrap(song.turbo)
            XCTAssertGreaterThan(turbo.beatsPerMinute, song.beatsPerMinute * 1.1, song.id)
            XCTAssertLessThanOrEqual(turbo.beatsPerMinute, Song.fastestTurbo, song.id)
            XCTAssertEqual(turbo.original, song)
            XCTAssertEqual(turbo.backdrop, song.backdrop)
            XCTAssertEqual(turbo.isWaltz, song.isWaltz)
            XCTAssertNil(turbo.turbo)
            XCTAssertNil(song.original)
        }
        XCTAssertEqual(Song.library[0].turbo?.title, "네온 런 터보")
        XCTAssertNil(WordSong.song(for: "바다")?.turbo)
        XCTAssertNil(DailyChallenge(date: .now).song.turbo)
    }

    func testTheSameNotesComeFaster() throws {
        for song in Song.library {
            let turbo = try XCTUnwrap(song.turbo)
            for difficulty in Difficulty.allCases {
                let name = "\(song.id)-\(difficulty.rawValue)"
                let chart = Chart(playing: song, difficulty: difficulty)
                let fast = Chart(playing: turbo, difficulty: difficulty)
                XCTAssertEqual(chart, Chart(song: song, difficulty: difficulty))
                XCTAssertEqual(fast.notes.map(\.lane), chart.notes.map(\.lane), name)
                XCTAssertEqual(fast.beatDuration, turbo.beatDuration, accuracy: 0.0001, name)
                XCTAssertLessThan(fast.duration, chart.duration, name)
                var engine = GameEngine(chart: fast)
                for move in AutoPlayer(chart: fast).moves {
                    _ = engine.tap(move.lane, at: move.time)
                }
                _ = engine.advance(to: fast.duration)
                XCTAssertEqual(engine.phase, .cleared, name)
                XCTAssertEqual(engine.board.mistakes, 0, name)
            }
        }
    }

    func testTurboOpensAfterAClearAndKeepsItsOwnRecord() throws {
        try withFlow { flow, store in
            let song = Song.library[1]
            flow.select(song)
            flow.difficulty = .easy
            XCTAssertNil(flow.turboSong)
            flow.start(autoPlays: true)
            let first = try finish(flow)
            XCTAssertEqual(first.suggestedTurbo, song.turbo)
            XCTAssertEqual(flow.turboSong, song.turbo)
            let turbo = try XCTUnwrap(song.turbo)
            XCTAssertEqual(store.best(for: turbo, difficulty: .easy), 0)
            XCTAssertTrue(store.songRecord(for: song).turboLevels.isEmpty)

            flow.startTurbo(song, autoPlays: true)
            let second = try finish(flow)
            XCTAssertEqual(second.song, turbo)
            XCTAssertTrue(second.isNewRecord)
            XCTAssertNil(second.suggestedTurbo)
            XCTAssertNil(second.suggestedDifficulty)
            XCTAssertEqual(store.best(for: turbo, difficulty: .easy), second.board.score)
            XCTAssertEqual(store.songRecord(for: song).turboLevels.map(\.difficulty), [.easy])
            XCTAssertEqual(flow.song, song)
            XCTAssertEqual(flow.nextSong, Song.library[2])

            flow.restart()
            guard case .playing(let session) = flow.screen else {
                return XCTFail("playing")
            }
            XCTAssertEqual(session.intro?.title, "심야 질주 터보")
            XCTAssertEqual(session.intro?.detail, "쉬움 · 157 BPM")
        }
    }

    func testTurboIsNotOfferedAfterAWeakOrUnrankedRun() {
        var board = ScoreBoard()
        (0..<10).forEach { _ in board.record(.perfect, offset: 0) }
        var result = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
        XCTAssertNotNil(result.suggestedTurbo)
        result.isUnranked = true
        XCTAssertNil(result.suggestedTurbo)
        (0..<4).forEach { _ in board.record(.miss) }
        result = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
        XCTAssertNil(result.suggestedTurbo)
        XCTAssertNil(GameResult(song: Song.library[0], difficulty: .normal, cleared: false, board: ScoreBoard()).suggestedTurbo)
    }
}

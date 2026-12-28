import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class ShuffleNotesTests: XCTestCase {
    private func withFlow(_ check: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "shuffle-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        try check(flow, store)
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    func testShuffledChartsCanAlwaysBePlayed() {
        for song in Song.library + Song.library.compactMap(\.turbo) {
            for seed in [1, 77, UInt64.max] {
                let chart = Chart(playing: song, difficulty: .master, noteSeed: seed)
                XCTAssertNotEqual(chart, Chart(playing: song, difficulty: .master), song.title)
                XCTAssertEqual(chart.beatDuration, song.beatDuration, accuracy: 0.0001, song.title)
                var engine = GameEngine(chart: chart)
                for move in AutoPlayer(chart: chart).moves {
                    _ = engine.tap(move.lane, at: move.time)
                }
                _ = engine.advance(to: chart.duration)
                XCTAssertEqual(engine.phase, .cleared, song.title)
                XCTAssertEqual(engine.board.mistakes, 0, song.title)
            }
        }
    }

    func testEveryPlayGetsNewNotesOnlyWhenTurnedOn() throws {
        try withFlow { flow, _ in
            flow.start()
            let usual = try game(in: flow).chart
            flow.restart()
            XCTAssertEqual(try game(in: flow).chart, usual)
            flow.settings.shufflesNotes = true
            flow.restart()
            let first = try game(in: flow)
            XCTAssertNotEqual(first.chart, usual)
            XCTAssertTrue(first.intro?.detail.hasSuffix("노트 섞음") == true)
            flow.restart()
            XCTAssertNotEqual(try game(in: flow).chart, first.chart)
            flow.settings.shufflesNotes = false
            flow.restart()
            XCTAssertEqual(try game(in: flow).chart, usual)
        }
    }

    func testPracticeKeepsTheNotesThatWereJustPlayed() throws {
        try withFlow { flow, _ in
            flow.settings.shufflesNotes = true
            flow.difficulty = .hard
            flow.start()
            let session = try game(in: flow)
            let moves = AutoPlayer(chart: session.chart).moves
            _ = session.frame(at: 0)
            for move in moves.prefix(moves.count / 2) {
                _ = session.frame(at: move.time)
                _ = session.tap(move.lane, at: move.time)
            }
            var now = session.time
            while session.phase == .playing, now < session.chart.duration + 1 {
                now += 1.0 / 30
                _ = session.frame(at: now)
            }
            XCTAssertEqual(session.phase, .failed)
            flow.finish(cleared: false)
            flow.startSection()
            let practice = try game(in: flow).chart
            XCTAssertFalse(practice.notes.isEmpty)
            for note in practice.notes {
                XCTAssertTrue(session.chart.notes.contains(note))
            }
        }
    }

    func testChallengesSharedWithOthersKeepTheirNotes() throws {
        try withFlow { flow, _ in
            flow.settings.shufflesNotes = true
            let date = Date(timeIntervalSince1970: 1_800_000_000)
            flow.startDaily(on: date)
            let daily = try game(in: flow).chart
            flow.startDaily(on: date)
            XCTAssertEqual(try game(in: flow).chart, daily)
            let word = WordSong.song(for: "바다")
            let song = try XCTUnwrap(word)
            flow.startWordSong(song)
            let first = try game(in: flow).chart
            flow.startWordSong(song)
            XCTAssertEqual(try game(in: flow).chart, first)
        }
    }

    func testRecordsAreKeptWithShuffledNotes() throws {
        try withFlow { flow, store in
            flow.settings.shufflesNotes = true
            flow.difficulty = .easy
            flow.start(autoPlays: true)
            let session = try game(in: flow)
            for step in 0...Int(session.chart.duration * 20) + 1 {
                _ = session.frame(at: Double(step) / 20)
            }
            XCTAssertEqual(session.phase, .cleared)
            flow.finish(cleared: true)
            XCTAssertEqual(store.best(for: flow.song, difficulty: .easy), session.board.score)
        }
    }
}

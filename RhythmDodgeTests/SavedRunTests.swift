import XCTest
@testable import RhythmDodge

@MainActor
final class SavedRunTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "saved-run-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: folder)
        }
        try body(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults),
                runStore: SavedRunStore(folder: folder)
            )
        )
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func play(_ session: GameSession, late: TimeInterval) {
        let noteTimes = Set(session.chart.notes.filter(\.kind.isHittable).map(\.time))
        var touches = AutoPlayer(chart: session.chart).moves.map { move in
            (time: noteTimes.contains(move.time) ? move.time + late : move.time, lane: move.lane, isTap: true)
        }
        for note in session.chart.notes where note.hold > 0 {
            touches.append((time: note.endTime, lane: note.lane, isTap: false))
        }
        touches.sort { $0.time < $1.time }
        var next = 0
        var now = 0.0
        while session.phase == .playing, now < session.chart.duration + 1 {
            _ = session.frame(at: now)
            now += 1.0 / 60
            while next < touches.count, touches[next].time <= now {
                let touch = touches[next]
                _ = touch.isTap ? session.tap(touch.lane, at: touch.time) : session.release(touch.lane, at: touch.time)
                next += 1
            }
        }
    }

    private func watch(_ session: GameSession) {
        var now = 0.0
        while session.phase == .playing, now < session.chart.duration + 1 {
            _ = session.frame(at: now)
            now += 1.0 / 60
        }
    }

    func testTheBestRunCanBeWatchedLaterEvenAfterSettingsChange() throws {
        try withFlow { flow in
            let song = Song.library[1]
            flow.select(song)
            flow.settings.mirrorsLanes = true
            flow.settings.shufflesNotes = true
            flow.settings.setInputOffset(milliseconds: 20)
            flow.start()
            let session = try game(in: flow)
            play(session, late: 0.02)
            XCTAssertEqual(session.phase, .cleared)
            flow.finish(cleared: true)
            let score = session.board.score
            XCTAssertEqual(flow.bestRun(of: song, flow.difficulty)?.score, score)
            XCTAssertTrue(flow.actions(for: song).contains(.best))
            XCTAssertFalse(flow.actions(for: Song.library[0]).contains(.best))
            flow.settings = GameSettings()
            flow.showSelection()
            flow.perform(.best, on: song)
            let replay = try game(in: flow)
            XCTAssertEqual(replay.watching, .best)
            XCTAssertEqual(replay.chart, session.chart)
            watch(replay)
            XCTAssertEqual(replay.board, session.board)
        }
    }

    func testAWorseRunDoesNotReplaceTheBestOne() throws {
        try withFlow { flow in
            flow.start()
            let good = try game(in: flow)
            play(good, late: 0)
            flow.finish(cleared: true)
            flow.start()
            let worse = try game(in: flow)
            XCTAssertEqual(flow.bestRun(of: flow.song, flow.difficulty)?.score, good.board.score)
            play(worse, late: 0.09)
            XCTAssertLessThan(worse.board.score, good.board.score)
            flow.finish(cleared: worse.phase == .cleared)
            XCTAssertEqual(flow.bestRun(of: flow.song, flow.difficulty)?.score, good.board.score)
        }
    }

    func testABetterRunReplacesTheOldOne() throws {
        try withFlow { flow in
            flow.start()
            let first = try game(in: flow)
            play(first, late: 0.06)
            XCTAssertEqual(first.phase, .cleared)
            flow.finish(cleared: true)
            XCTAssertEqual(flow.bestRun(of: flow.song, flow.difficulty)?.score, first.board.score)
            flow.start()
            let better = try game(in: flow)
            play(better, late: 0)
            flow.finish(cleared: true)
            XCTAssertGreaterThan(better.board.score, first.board.score)
            XCTAssertEqual(flow.bestRun(of: flow.song, flow.difficulty)?.score, better.board.score)
        }
    }

    func testWatchingTheBestRunRecordsNothing() throws {
        try withFlow { flow in
            flow.start()
            play(try game(in: flow), late: 0)
            flow.finish(cleared: true)
            let stats = flow.stats
            flow.watchBest(of: flow.song, flow.difficulty)
            flow.restart()
            XCTAssertEqual(try game(in: flow).watching, .best)
            flow.finish(cleared: true)
            guard case .select = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertEqual(flow.stats, stats)
        }
    }

    func testTheBestRunCanBeWatchedSlowly() throws {
        try withFlow { flow in
            flow.start()
            let played = try game(in: flow)
            play(played, late: 0.03)
            flow.finish(cleared: true)
            flow.watchBest(of: flow.song, flow.difficulty)
            let best = try game(in: flow)
            _ = best.frame(at: 0)
            _ = best.frame(at: 5)
            flow.toggleSlowView()
            let slow = try game(in: flow)
            XCTAssertEqual(slow.watching, .best)
            XCTAssertEqual(slow.viewRate, 0.5)
            XCTAssertEqual(slow.time, 5, accuracy: 0.001)
            _ = slow.frame(at: 0)
            _ = slow.frame(at: slow.chart.duration * 2)
            XCTAssertEqual(slow.board.score, played.board.score)
        }
    }

    func testForgettingASongClearsOnlyThatSong() throws {
        try withFlow { flow in
            let songs = [Song.library[0], Song.library[1]]
            for song in songs {
                XCTAssertFalse(flow.hasRecords(of: song))
                flow.select(song)
                flow.start()
                play(try game(in: flow), late: 0)
                flow.finish(cleared: true)
                XCTAssertTrue(flow.hasRecords(of: song))
                flow.showSelection()
            }
            let stats = flow.stats
            flow.forgetRecords(of: songs[0])
            XCTAssertFalse(flow.hasRecords(of: songs[0]))
            XCTAssertNil(flow.bestRun(of: songs[0], flow.difficulty))
            XCTAssertTrue(flow.hasRecords(of: songs[1]))
            XCTAssertNotNil(flow.bestRun(of: songs[1], flow.difficulty))
            XCTAssertEqual(flow.stats, stats)
        }
    }

    func testASongWithoutASavedRunHasNothingToWatch() throws {
        try withFlow { flow in
            XCTAssertNil(flow.bestRun(of: Song.library[0], .easy))
            flow.watchBest(of: Song.library[0], .easy)
            guard case .select = flow.screen else {
                throw UnexpectedScreen()
            }
        }
    }

    func testOnlySongsFromTheListAreKept() {
        XCTAssertTrue(SavedRunStore.keepsRuns(of: Song.library[0]))
        XCTAssertFalse(SavedRunStore.keepsRuns(of: DailyChallenge(date: .now).song))
    }
}

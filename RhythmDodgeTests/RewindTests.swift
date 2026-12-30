import XCTest
@testable import RhythmDodge

@MainActor
final class RewindTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "rewind-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(AppFlow(settingsStore: SettingsStore(defaults: defaults), statsStore: PlayerStatsStore(defaults: defaults)))
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func thirdPart(of flow: AppFlow) -> PracticePart {
        PracticePart.parts(of: flow.song, flow.difficulty)[2].only
    }

    private func play(_ session: GameSession, until end: TimeInterval) {
        var player = AutoPlayer(chart: session.chart)
        _ = session.frame(at: 0)
        let zero = -session.startTime
        for move in player.movesDue(at: end) {
            _ = session.frame(at: move.time + zero)
            _ = session.tap(move.lane, at: move.time + zero)
        }
        _ = session.frame(at: end + zero)
    }

    func testAMistakeGoesBackTwoSeconds() throws {
        try withFlow { flow in
            flow.settings.rewindsOnMistake = true
            let part = thirdPart(of: flow)
            flow.practice(part)
            let first = try game(in: flow)
            let notes = first.chart.notes.filter { $0.kind.isHittable }
            let missed = notes[notes.count - 2]
            play(first, until: missed.time - 0.05)
            XCTAssertTrue(try game(in: flow) === first)
            _ = first.frame(at: missed.time + 0.2 - first.startTime)
            let second = try game(in: flow)
            XCTAssertFalse(second === first)
            XCTAssertNil(second.intro)
            let opening = try XCTUnwrap(second.chart.notes.first).time
            XCTAssertGreaterThanOrEqual(opening, max(missed.time - PracticePart.rewindSeconds, part.start))
            XCTAssertLessThanOrEqual(opening, missed.time)
            XCTAssertEqual(second.chart.notes.last, first.chart.notes.last)
            _ = first.frame(at: first.chart.duration + 1 - first.startTime)
            XCTAssertTrue(try game(in: flow) === second)
            flow.restart()
            XCTAssertEqual(try game(in: flow).chart, first.chart)
        }
    }

    func testAnEarlyMistakeStaysInsideThePart() throws {
        try withFlow { flow in
            flow.settings.rewindsOnMistake = true
            let part = thirdPart(of: flow)
            flow.practice(part)
            let first = try game(in: flow)
            let note = try XCTUnwrap(first.chart.notes.first { $0.kind.isHittable })
            _ = first.frame(at: 0)
            _ = first.frame(at: note.time + 0.2 - first.startTime)
            let second = try game(in: flow)
            XCTAssertFalse(second === first)
            XCTAssertEqual(second.chart, first.chart)
        }
    }

    func testARewoundRunDoesNotCountAsClean() throws {
        try withFlow { flow in
            flow.settings.rewindsOnMistake = true
            flow.practice(thirdPart(of: flow))
            let first = try game(in: flow)
            _ = first.frame(at: 0)
            _ = first.frame(at: first.chart.duration - 1 - first.startTime)
            let second = try game(in: flow)
            XCTAssertFalse(second === first)
            play(second, until: second.chart.duration)
            XCTAssertEqual(second.phase, .cleared)
            flow.finish(cleared: true)
            guard case .result(let result) = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertTrue(result.isSection)
            XCTAssertEqual(result.cleanRuns, 0)
        }
    }

    func testSongsAreNeverRewound() throws {
        try withFlow { flow in
            flow.settings.rewindsOnMistake = true
            flow.start()
            let song = try game(in: flow)
            let note = try XCTUnwrap(song.chart.notes.first { $0.kind.isHittable })
            _ = song.frame(at: 0)
            _ = song.frame(at: note.time + 0.2)
            XCTAssertGreaterThan(song.board.count(of: .miss), 0)
            XCTAssertTrue(try game(in: flow) === song)
        }
    }

    func testTheSettingIsKept() throws {
        var settings = GameSettings()
        settings.rewindsOnMistake = true
        let saved = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertTrue(saved.rewindsOnMistake)
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).rewindsOnMistake)
        XCTAssertEqual(SettingsTopic.matching("되감기"), [.rewind])
    }
}

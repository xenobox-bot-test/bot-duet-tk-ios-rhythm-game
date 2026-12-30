import XCTest
@testable import RhythmDodge

@MainActor
final class MistakeMapTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "mistake-map-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults)), store)
    }

    private func leaveEveryNote(in flow: AppFlow) throws {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        _ = session.frame(at: 0)
        let length = session.chart.duration
        for step in 1...200 where session.phase == .playing {
            _ = session.frame(at: length * Double(step) / 200)
        }
        flow.finish(cleared: session.phase == .cleared)
    }

    func testTheHardestPartHasTheMostMistakes() {
        var map = MistakeMap()
        XCTAssertNil(map.hardestPart)
        map.add([10, 52, 55, 58], in: 60)
        XCTAssertEqual(map.hardestPart, 5)
        XCTAssertEqual(map.levels.count, MistakeMap.steps)
        XCTAssertEqual(map.levels.max(), 1)
    }

    func testAFewMistakesAreNotAHabit() {
        var map = MistakeMap()
        map.add([1, 2], in: 60)
        XCTAssertNil(map.hardestPart)
    }

    func testOldMistakesFade() {
        var map = MistakeMap()
        map.add([1, 2, 3, 4], in: 60)
        XCTAssertEqual(map.hardestPart, 0)
        map.add([31, 32, 33, 34], in: 60)
        XCTAssertEqual(map.hardestPart, 3)
        for _ in 0..<20 {
            map.add([], in: 60)
        }
        XCTAssertNil(map.hardestPart)
        XCTAssertLessThan(map.levels.max() ?? 1, 0.1)
    }

    func testTimesOutsideTheSongStayOnTheEdges() {
        var map = MistakeMap()
        map.add([-4, 90], in: 60)
        XCTAssertEqual(map.weights.first, 1)
        XCTAssertEqual(map.weights.last, 1)
        map.add([5], in: 0)
        XCTAssertEqual(map.weights.reduce(0, +), 1.6, accuracy: 0.001)
    }

    func testAPlayLeavesItsMistakesUntilTheSongIsForgotten() throws {
        try withFlow { flow, store in
            let song = flow.song
            XCTAssertNil(flow.mistakes(in: song, flow.difficulty))
            flow.start()
            try leaveEveryNote(in: flow)
            let map = try XCTUnwrap(flow.mistakes(in: song, flow.difficulty))
            XCTAssertGreaterThan(map.weights.reduce(0, +), 0)
            XCTAssertNil(flow.mistakes(in: song, .master))
            store.forget(song)
            XCTAssertNil(flow.mistakes(in: song, flow.difficulty))
        }
    }

    func testTheHardPartIsOfferedInTheSongMenu() throws {
        try withFlow { flow, store in
            let song = Song.library[3]
            flow.perform(.hardPart, on: song)
            guard case .select = flow.screen else {
                throw UnexpectedScreen()
            }
            let second = song.length / Double(PracticePart.count) * 1.5
            store.addMistakes(at: [second, second, second], in: song, difficulty: flow.difficulty)
            XCTAssertTrue(flow.actions(for: song).contains(.hardPart))
            XCTAssertFalse(flow.actions(for: Song.library[4]).contains(.hardPart))
            flow.perform(.hardPart, on: song)
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertEqual(flow.song, song)
            XCTAssertTrue(session.neverFails)
            XCTAssertGreaterThan(session.chart.notes.first?.time ?? 0, song.length / Double(PracticePart.count) - 1)
        }
    }

    func testPracticeAndOtherSongsLeaveNoMistakes() throws {
        try withFlow { flow, store in
            flow.practice(PracticePart(song: flow.song, difficulty: flow.difficulty, index: 0))
            try leaveEveryNote(in: flow)
            XCTAssertNil(flow.mistakes(in: flow.song, flow.difficulty))
            let daily = DailyChallenge(date: .now).song
            store.addMistakes(at: [1, 2, 3], in: daily, difficulty: .normal)
            XCTAssertNil(store.mistakes(in: daily, difficulty: .normal))
        }
    }
}

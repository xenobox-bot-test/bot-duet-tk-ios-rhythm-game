import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class FirstHintTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "hints-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults),
                selectionStore: SelectionStore(defaults: defaults)
            )
        )
    }

    private func hint(in flow: AppFlow) throws -> String? {
        flow.start()
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        let hint = session.intro?.hint
        flow.showSelection()
        return hint
    }

    func testEachHintIsShownThreeTimesAndThenTheNextOne() throws {
        try withFlow { flow in
            flow.difficulty = .easy
            let hints = try (0..<10).map { _ in try hint(in: flow) }
            let heart = FirstHint.heart.text
            let shield = FirstHint.shield.text
            let bolt = FirstHint.bolt.text
            XCTAssertEqual(hints, [heart, heart, heart, shield, shield, shield, bolt, bolt, bolt, nil])
            flow.difficulty = .master
            XCTAssertEqual(try hint(in: flow), FirstHint.slide.text)
        }
    }

    func testAHintNeedsTheThingToBeInTheChart() {
        let beat = Note(id: 0, kind: .beat, lane: .left, time: 1)
        let wall = Note(id: 1, kind: .obstacle, lane: .left, time: 2)
        let other = Note(id: 2, kind: .obstacle, lane: .right, time: 2)
        let slide = Note(id: 3, kind: .obstacle, lane: .right, time: 3, origin: .center)
        func next(_ notes: [Note]) -> FirstHint? {
            FirstHint.next(for: Chart(notes: notes, approachTime: 1, duration: 5), shown: [:])
        }
        XCTAssertNil(next([beat, wall]))
        XCTAssertEqual(next([beat, wall, other]), .doubleWall)
        XCTAssertEqual(next([beat, wall, other, slide]), .slide)
    }

    func testADemoDoesNotUseUpHints() throws {
        try withFlow { flow in
            flow.watchDemo()
            guard case .playing(let session) = flow.screen else {
                throw UnexpectedScreen()
            }
            XCTAssertNil(session.intro?.hint)
            flow.showSelection()
            XCTAssertEqual(try hint(in: flow), FirstHint.heart.text)
        }
    }
}

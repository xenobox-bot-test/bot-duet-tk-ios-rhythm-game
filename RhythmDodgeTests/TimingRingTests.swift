import XCTest
@testable import RhythmDodge

@MainActor
final class TimingRingTests: XCTestCase {
    private let notes = [
        Note(id: 0, kind: .obstacle, lane: .center, time: 1),
        Note(id: 1, kind: .beat, lane: .left, time: 2),
        Note(id: 2, kind: .beat, lane: .right, time: 2.5)
    ]

    func testTheRingFollowsTheNextNoteAndShrinks() throws {
        XCTAssertNil(TimingRing(notes: notes, at: 1))
        let early = try XCTUnwrap(TimingRing(notes: notes, at: 1.4))
        let late = try XCTUnwrap(TimingRing(notes: notes, at: 1.9))
        XCTAssertEqual(early.lane, .left)
        XCTAssertGreaterThan(early.scale, late.scale)
        XCTAssertLessThan(early.opacity, late.opacity)
        XCTAssertEqual(TimingRing(notes: notes, at: 2)?.scale, 1)
        XCTAssertEqual(TimingRing(notes: notes, at: 2.1)?.lane, .right)
        XCTAssertNil(TimingRing(notes: notes, at: 2.6))
        XCTAssertNil(TimingRing(notes: [], at: 0))
    }

    private func scene(shows: Bool, rules: GameRules = GameRules()) -> GameScene {
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 5), rules: rules)
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600), showsTimingRing: shows)
        scene.update(100)
        scene.update(101.5)
        return scene
    }

    func testTheSceneShowsItOnlyWhenChosen() throws {
        let drawn = scene(shows: true)
        XCTAssertGreaterThan(try XCTUnwrap(drawn.timingRingScale), 1)
        drawn.update(103)
        XCTAssertNil(drawn.timingRingScale)
        XCTAssertNil(scene(shows: false).timingRingScale)
        XCTAssertNil(scene(shows: true, rules: GameRules(hidesNotes: true)).timingRingScale)
    }

    func testTheChoiceIsSaved() throws {
        var settings = GameSettings()
        XCTAssertFalse(settings.showsTimingRing)
        settings.showsTimingRing = true
        let data = try JSONEncoder().encode(settings)
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: data).showsTimingRing)
    }
}

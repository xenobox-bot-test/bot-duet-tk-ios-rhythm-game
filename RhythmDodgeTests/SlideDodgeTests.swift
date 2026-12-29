import XCTest
@testable import RhythmDodge

@MainActor
final class SlideDodgeTests: XCTestCase {
    private func chart(_ notes: [Note], duration: TimeInterval = 4) -> Chart {
        Chart(notes: notes, approachTime: 1, duration: duration)
    }

    func testSlidingAwayDodgesAnObstacle() {
        let wall = Note(id: 0, kind: .obstacle, lane: .center, time: 2)
        var early = GameEngine(chart: chart([wall]))
        XCTAssertEqual(early.slide(to: .left, at: 1.2), [])
        XCTAssertEqual(early.lane, .left)
        XCTAssertEqual(early.advance(to: 3), [.obstacleDodged(wall)])
        var late = GameEngine(chart: chart([wall]))
        _ = late.slide(to: .right, at: 1.86)
        XCTAssertEqual(late.advance(to: 3), [.obstacleDodged(wall, isClose: true)])
        XCTAssertEqual(late.board.closeDodges, 1)
    }

    func testSlidingIntoAnObstacleHurts() {
        let wall = Note(id: 0, kind: .obstacle, lane: .left, time: 2)
        var engine = GameEngine(chart: chart([wall]))
        XCTAssertEqual(engine.slide(to: .left, at: 2), [.obstacleHit(wall)])
    }

    func testSlidingDoesNotHitNotes() {
        let note = Note(id: 0, kind: .beat, lane: .left, time: 1)
        var engine = GameEngine(chart: chart([note]))
        XCTAssertEqual(engine.slide(to: .left, at: 1), [])
        XCTAssertEqual(engine.tap(.left, at: 1), [.judged(note, .perfect)])
    }

    func testAHeldNoteKeepsThePlayerInPlace() {
        let note = Note(id: 0, kind: .beat, lane: .left, time: 1, hold: 1)
        var engine = GameEngine(chart: chart([note]))
        _ = engine.tap(.left, at: 1)
        XCTAssertEqual(engine.slide(to: .right, at: 1.5), [])
        XCTAssertEqual(engine.lane, .left)
        XCTAssertEqual(engine.advance(to: 2.5), [.holdCompleted(note)])
        _ = engine.slide(to: .right, at: 2.6)
        XCTAssertEqual(engine.lane, .right)
    }

    func testTheFingerMustCrossClearlyIntoTheNextLane() {
        let layout = FieldLayout(size: CGSize(width: 300, height: 600))
        XCTAssertNil(layout.slideLane(from: .left, toX: 60))
        XCTAssertNil(layout.slideLane(from: .left, toX: 110))
        XCTAssertEqual(layout.slideLane(from: .left, toX: 130), .center)
        XCTAssertEqual(layout.slideLane(from: .left, toX: 250), .right)
        XCTAssertNil(layout.slideLane(from: .center, toX: 90))
        XCTAssertEqual(layout.slideLane(from: .center, toX: 70), .left)
        XCTAssertNil(layout.slideLane(from: .left, toX: -30))
        XCTAssertNil(layout.slideLane(from: .right, toX: 400))
    }

    func testAReplayRepeatsTheSlides() throws {
        let notes = [
            Note(id: 0, kind: .obstacle, lane: .center, time: 1.5),
            Note(id: 1, kind: .beat, lane: .left, time: 2),
            Note(id: 2, kind: .obstacle, lane: .left, time: 2.5)
        ]
        let session = GameSession(chart: chart(notes))
        _ = session.frame(at: 0)
        _ = session.slide(to: .left, at: 1.2)
        _ = session.tap(.left, at: 2)
        _ = session.slide(to: .center, at: 2.3)
        _ = session.frame(at: 4.5)
        XCTAssertEqual(session.phase, .cleared)
        XCTAssertEqual(session.board.obstacleHits, 0)
        XCTAssertEqual(session.board.count(of: .perfect), 1)
        let replay = try XCTUnwrap(session.makeReplay(intro: nil, feedback: nil))
        XCTAssertEqual(replay.slide(to: .right, at: 0), [])
        for step in 0...450 {
            _ = replay.frame(at: Double(step) / 100)
        }
        XCTAssertEqual(replay.board, session.board)
        XCTAssertEqual(replay.lane, session.lane)
    }

    func testTheSettingIsOffAtFirstAndKept() throws {
        XCTAssertFalse(GameSettings().slidesToDodge)
        var settings = GameSettings()
        settings.slidesToDodge = true
        let data = try JSONEncoder().encode(settings)
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: data).slidesToDodge)
    }

    func testTheSceneMovesThePlayerWithoutHittingNotes() {
        let session = GameSession(chart: chart([Note(id: 0, kind: .beat, lane: .right, time: 2)]))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600), slidesToDodge: true)
        scene.update(100)
        scene.update(101.9)
        scene.slide(to: .right, at: 102)
        XCTAssertEqual(session.lane, .right)
        XCTAssertEqual(session.board.hitCount, 0)
        scene.tap(.right, at: 102)
        XCTAssertEqual(session.board.hitCount, 1)
    }
}

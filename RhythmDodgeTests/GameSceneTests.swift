import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class GameSceneTests: XCTestCase {
    private let size = CGSize(width: 300, height: 600)

    private func makeScene(_ notes: [Note], duration: Double = 5, autoPlays: Bool = false) -> GameScene {
        let chart = Chart(notes: notes, approachTime: 1, duration: duration)
        return GameScene(session: GameSession(chart: chart, autoPlays: autoPlays), size: size)
    }

    func testNotesAppearAndLeaveTheField() {
        let scene = makeScene([Note(id: 7, kind: .beat, lane: .left, time: 2)])
        scene.update(100)
        XCTAssertTrue(scene.visibleNoteIDs.isEmpty)
        scene.update(101.1)
        XCTAssertEqual(scene.visibleNoteIDs, [7])
        scene.update(104)
        XCTAssertTrue(scene.visibleNoteIDs.isEmpty)
    }

    func testHitBeatIsRemovedFromTheField() {
        let scene = makeScene([Note(id: 3, kind: .beat, lane: .right, time: 1)])
        scene.update(100)
        scene.update(100.9)
        scene.tap(.right, at: 101)
        XCTAssertTrue(scene.visibleNoteIDs.isEmpty)
    }

    func testTapsBeforeTheFirstFrameAreIgnored() {
        let session = GameSession(chart: Chart(notes: [], approachTime: 1, duration: 5))
        XCTAssertEqual(session.tap(.left, at: 1), [])
        XCTAssertEqual(session.lane, .center)
    }

    func testATapLightsOnlyItsLane() {
        let scene = makeScene([])
        scene.tap(.left, at: 99)
        XCTAssertEqual(scene.brightness(of: .left), 0)
        scene.update(100)
        scene.tap(.left, at: 100.2)
        XCTAssertGreaterThan(scene.brightness(of: .left), 0)
        XCTAssertEqual(scene.brightness(of: .center), 0)
        XCTAssertEqual(scene.brightness(of: .right), 0)
    }

    func testResizeKeepsThePlayerOnTheHitLine() {
        let scene = makeScene([])
        scene.size = CGSize(width: 600, height: 1000)
        let layout = FieldLayout(size: scene.size)
        XCTAssertEqual(scene.playerPosition.x, layout.x(of: .center), accuracy: 0.001)
        XCTAssertEqual(scene.playerPosition.y, layout.hitLineY, accuracy: 0.001)
    }

    func testFinishIsReportedOnce() {
        let scene = makeScene([], duration: 1)
        var results: [Bool] = []
        scene.onFinish = { results.append($0) }
        scene.update(100)
        scene.update(101)
        scene.update(102)
        XCTAssertEqual(results, [true])
    }

    func testAutoPlayClearsARealSongFrameByFrame() {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let session = GameSession(chart: chart, autoPlays: true)
        let scene = GameScene(session: session, size: size)
        var now = 100.0
        while session.phase == .playing, now < 100 + chart.duration + 1 {
            scene.update(now)
            now += 1.0 / 30
        }
        XCTAssertEqual(session.phase, .cleared)
        XCTAssertEqual(session.board.count(of: .miss), 0)
        XCTAssertEqual(session.board.obstacleHits, 0)
    }
}

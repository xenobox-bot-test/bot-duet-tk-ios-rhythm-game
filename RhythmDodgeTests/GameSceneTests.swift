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

    func testTheBigComboAppearsOnlyWhenAsked() throws {
        let notes = (0..<8).map { Note(id: $0, kind: .beat, lane: .left, time: 1 + Double($0) * 0.5) }
        let chart = Chart(notes: notes, approachTime: 1, duration: 8)
        for isShown in [true, false] {
            let session = GameSession(chart: chart, autoPlays: true)
            let scene = GameScene(session: session, size: size, showsBigCombo: isShown)
            scene.update(100)
            for step in 1...150 {
                scene.update(100 + Double(step) / 60)
            }
            XCTAssertLessThan(session.board.combo, ScoreBoard.shownCombo)
            XCTAssertGreaterThan(session.board.combo, 0)
            XCTAssertNil(scene.bigComboText)
            for step in 151...330 {
                scene.update(100 + Double(step) / 60)
            }
            XCTAssertEqual(session.board.combo, 8)
            XCTAssertEqual(scene.bigComboText, isShown ? "8" : nil)
        }
        var settings = GameSettings()
        XCTAssertFalse(settings.showsBigCombo)
        settings.showsBigCombo = true
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings)), settings)
    }

    func testRingsSpreadOnlyWhileANoteIsHeld() {
        for reducesMotion in [false, true] {
            let chart = Chart(notes: [Note(id: 3, kind: .beat, lane: .right, time: 1, hold: 1)], approachTime: 1, duration: 5)
            let scene = GameScene(session: GameSession(chart: chart), size: size, reducesMotion: reducesMotion)
            scene.update(100)
            scene.update(100.9)
            XCTAssertEqual(scene.holdRings, 0)
            scene.tap(.right, at: 101)
            for step in 1...50 {
                scene.update(101 + Double(step) / 60)
            }
            let rings = scene.holdRings
            XCTAssertEqual(rings > 3, !reducesMotion)
            scene.release(.right, at: 101.95)
            for step in 60...120 {
                scene.update(101 + Double(step) / 60)
            }
            XCTAssertEqual(scene.holdRings, rings)
        }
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

    func testTheLaneGlowsRedBeforeAnObstacleArrives() {
        let scene = makeScene([Note(id: 0, kind: .obstacle, lane: .center, time: 2)])
        scene.update(100)
        scene.update(101.2)
        XCTAssertEqual(scene.warningStrength, 0)
        scene.update(101.6)
        let early = scene.warningStrength
        XCTAssertGreaterThan(early, 0)
        scene.update(101.85)
        XCTAssertGreaterThan(scene.warningStrength, early)
        scene.tap(.left, at: 101.86)
        scene.update(101.87)
        XCTAssertEqual(scene.warningStrength, 0)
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

    func testFiftyHitsInARowAreCelebratedOnce() {
        let notes = (0..<52).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
        let scene = makeScene(notes, duration: 20, autoPlays: true)
        scene.update(100)
        for index in 0..<49 {
            scene.update(101.01 + Double(index) * 0.25)
        }
        XCTAssertNil(scene.shownMilestone)
        scene.update(101.01 + 49 * 0.25)
        XCTAssertEqual(scene.shownMilestone, "50 콤보!")
    }

    func testComingBackAfterALostComboIsCheered() throws {
        let notes = (0..<46).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
        let scene = makeScene(notes, duration: 20)
        scene.update(100)
        for index in 0..<45 where index != 24 {
            XCTAssertNil(scene.shownComeback)
            scene.tap(.center, at: 101 + Double(index) * 0.25)
            scene.update(101.01 + Double(index) * 0.25)
        }
        XCTAssertEqual(scene.shownComeback, Comeback.text)
        XCTAssertLessThanOrEqual(try XCTUnwrap(scene.bannerWidths.max()), scene.size.width * 0.91)
    }

    func testALongComboThatBreaksIsNamed() {
        for (hits, expected) in [(19, nil), (24, "24 콤보에서 끊겼어요")] as [(Int, String?)] {
            let notes = (0...hits).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
            let scene = makeScene(notes, duration: 20)
            scene.update(100)
            for index in 0..<hits {
                scene.tap(.center, at: 101 + Double(index) * 0.25)
                scene.update(101.01 + Double(index) * 0.25)
            }
            XCTAssertNil(scene.lostComboText)
            scene.update(102 + Double(hits) * 0.25)
            XCTAssertEqual(scene.lostComboText, expected)
        }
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

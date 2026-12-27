import XCTest
@testable import RhythmDodge

@MainActor
final class StarFieldTests: XCTestCase {
    private let size = CGSize(width: 300, height: 600)

    func testStarsFallAndComeBackAtTheTop() {
        var field = StarField(count: 40, seed: 3)
        let before = field.stars.map { field.position(of: $0, in: size) }
        field.advance(to: 10, isFever: false)
        XCTAssertEqual(field.travel, 0)
        field.advance(to: 10.5, isFever: false)
        for (star, old) in zip(field.stars, before) {
            let new = field.position(of: star, in: size)
            XCTAssertEqual(new.x, old.x)
            XCTAssertTrue(new.y < old.y || old.y < 20)
        }
        for second in 11...200 {
            field.advance(to: Double(second), isFever: true)
            for star in field.stars {
                XCTAssertTrue((0...size.height).contains(field.position(of: star, in: size).y))
            }
        }
    }

    func testTheFeverMakesTheStarsFaster() {
        var calm = StarField(count: 1, seed: 1)
        var fever = StarField(count: 1, seed: 1)
        for time in [0.0, 1, 2] {
            calm.advance(to: time, isFever: false)
            fever.advance(to: time, isFever: true)
        }
        XCTAssertEqual(calm.travel, 2 * StarField.cruiseSpeed, accuracy: 0.0001)
        XCTAssertEqual(fever.travel, 2 * StarField.feverSpeed, accuracy: 0.0001)
    }

    func testStarsStandStillWithReducedMotionOrWhilePaused() {
        let chart = Chart(notes: [], approachTime: 1, duration: 30)
        for reducesMotion in [false, true] {
            let session = GameSession(chart: chart)
            let scene = GameScene(session: session, size: size, reducesMotion: reducesMotion)
            scene.update(100)
            scene.update(102)
            XCTAssertEqual(scene.starTravel > 0, !reducesMotion)
            let travel = scene.starTravel
            session.pause()
            scene.update(105)
            XCTAssertEqual(scene.starTravel, travel)
        }
    }

    func testACloseDodgeShowsTheDoubledPointsDuringTheFever() {
        let beats = (0..<20).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
        let wall = Note(id: 20, kind: .obstacle, lane: .center, time: 6.5)
        let session = GameSession(chart: Chart(notes: beats + [wall], approachTime: 1, duration: 9))
        let scene = GameScene(session: session, size: size)
        scene.update(100)
        for beat in beats {
            scene.tap(.center, at: 100 + beat.time)
        }
        XCTAssertEqual(session.board.fevers, 1)
        scene.tap(.left, at: 106.35)
        scene.update(106.7)
        XCTAssertEqual(session.board.closeDodges, 1)
        XCTAssertEqual(scene.shownCloseDodge, "아슬아슬! +1000")
    }
}

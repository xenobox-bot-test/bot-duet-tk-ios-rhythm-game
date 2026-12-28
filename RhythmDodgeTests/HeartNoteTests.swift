import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class HeartNoteTests: XCTestCase {
    private let wall = Note(id: 0, kind: .obstacle, lane: .center, time: 1)
    private let heart = Note(id: 1, kind: .heart, lane: .left, time: 2)

    private var chart: Chart {
        Chart(notes: [wall, heart], approachTime: 1, duration: 4)
    }

    func testHittingAHeartRestoresHealth() {
        var game = GameEngine(chart: chart)
        _ = game.advance(to: 1.5)
        XCTAssertEqual(game.board.health, 80)
        XCTAssertEqual(game.tap(.left, at: 2), [.judged(heart, .perfect)])
        XCTAssertEqual(game.board.health, 97)
        XCTAssertFalse(game.hasShield)
    }

    func testAMissedHeartRestoresNothing() {
        var game = GameEngine(chart: chart)
        _ = game.advance(to: 3)
        XCTAssertEqual(game.board.health, 72)
    }

    func testHealthNeverGoesOverTheMaximum() {
        var game = GameEngine(chart: Chart(notes: [heart], approachTime: 1, duration: 4))
        _ = game.tap(.left, at: 2)
        XCTAssertEqual(game.board.health, ScoreBoard.maximumHealth)
    }

    func testEveryChartHasAHeartThatIsNeverHeld() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let hearts = Chart(song: song, difficulty: difficulty).notes.filter { $0.kind == .heart }
                XCTAssertFalse(hearts.isEmpty, "\(song.title) \(difficulty.title)")
                XCTAssertTrue(hearts.allSatisfy { !$0.isHold }, song.title)
            }
        }
    }

    func testAHeartHasItsOwnMarkAndTellsWhatItGave() {
        let session = GameSession(chart: Chart(notes: [heart], approachTime: 1, duration: 4))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(101.9)
        XCTAssertTrue(scene.hasMark(onNote: 1))
        XCTAssertNil(scene.shownHeart)
        scene.tap(.left, at: 102)
        XCTAssertEqual(scene.shownHeart, "체력 +15")
    }

    func testTheHeartStaysInsideItsNote() {
        let box = NoteMark.heart(radius: 10).boundingBoxOfPath
        XCTAssertEqual(box.minY, -10, accuracy: 0.01)
        XCTAssertLessThanOrEqual(box.maxY, 11)
        XCTAssertLessThanOrEqual(box.width, 20)
        XCTAssertEqual(box.midX, 0, accuracy: 0.01)
    }
}

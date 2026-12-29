import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class BoltNoteTests: XCTestCase {
    private let bolt = Note(id: 0, kind: .bolt, lane: .left, time: 1)

    func testHittingABoltFillsHalfOfTheGauge() {
        var game = GameEngine(chart: Chart(notes: [bolt], approachTime: 1, duration: 4))
        XCTAssertEqual(game.tap(.left, at: 1), [.judged(bolt, .perfect)])
        XCTAssertEqual(game.board.feverCharge, ScoreBoard.boltCharge + 2)
        XCTAssertEqual(game.board.fevers, 0)
        XCTAssertFalse(game.hasShield)
    }

    func testAMissedBoltGivesNothing() {
        var game = GameEngine(chart: Chart(notes: [bolt], approachTime: 1, duration: 4))
        _ = game.advance(to: 2)
        XCTAssertEqual(game.board.feverCharge, 0)
    }

    func testABoltCanStartTheFever() {
        let beats = (1...9).map { Note(id: $0, kind: .beat, lane: .left, time: Double($0)) }
        let last = Note(id: 10, kind: .bolt, lane: .left, time: 10)
        var game = GameEngine(chart: Chart(notes: beats + [last], approachTime: 1, duration: 20))
        for beat in beats {
            XCTAssertFalse(game.tap(.left, at: beat.time).contains(.feverStarted))
        }
        XCTAssertEqual(game.tap(.left, at: 10), [.judged(last, .perfect), .feverStarted])
        XCTAssertTrue(game.board.isFever(at: 10 + ScoreBoard.feverDuration - 0.1))
    }

    func testABoltDuringTheFeverMakesItLonger() {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect, offset: 0, at: 5) }
        XCTAssertEqual(board.fevers, 1)
        board.recordBolt(at: 6)
        XCTAssertEqual(board.fevers, 1)
        XCTAssertEqual(board.feverCharge, 0)
        let end = 5 + ScoreBoard.feverDuration + ScoreBoard.boltExtension
        XCTAssertTrue(board.isFever(at: end - 0.1))
        XCTAssertFalse(board.isFever(at: end))
    }

    func testEveryChartHasABoltThatIsNeverHeld() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let bolts = Chart(song: song, difficulty: difficulty).notes.filter { $0.kind == .bolt }
                XCTAssertFalse(bolts.isEmpty, "\(song.title) \(difficulty.title)")
                XCTAssertTrue(bolts.allSatisfy { !$0.isHold }, song.title)
            }
        }
    }

    func testABoltHasItsOwnMarkColorAndText() {
        let session = GameSession(chart: Chart(notes: [bolt], approachTime: 1, duration: 4))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(100.9)
        XCTAssertTrue(scene.hasMark(onNote: 0))
        XCTAssertNil(scene.shownBolt)
        scene.tap(.left, at: 101)
        XCTAssertEqual(scene.shownBolt, "번개!")
        for colors in NoteColors.allCases {
            for other in [colors.beat, colors.obstacle, colors.shield, colors.heart] {
                XCTAssertGreaterThan(colors.bolt.distance(to: other), 0.55, colors.rawValue)
            }
        }
    }

    func testTheBoltStaysInsideItsNote() {
        let box = NoteMark.bolt(radius: 10).boundingBoxOfPath
        XCTAssertEqual(box.height, 20, accuracy: 0.01)
        XCTAssertLessThanOrEqual(box.width, 14)
        XCTAssertEqual(box.midX, 0, accuracy: 0.01)
    }
}

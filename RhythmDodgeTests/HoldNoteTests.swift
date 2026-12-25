import XCTest
@testable import RhythmDodge

@MainActor
final class HoldNoteTests: XCTestCase {
    private let note = Note(id: 0, kind: .beat, lane: .left, time: 1, hold: 1)

    private var chart: Chart {
        Chart(notes: [note], approachTime: 1, duration: 3)
    }

    func testHoldingToTheEndEarnsPoints() {
        var game = GameEngine(chart: chart)
        XCTAssertEqual(game.tap(.left, at: 1), [.judged(note, .perfect)])
        XCTAssertEqual(game.holding, note)
        XCTAssertEqual(game.advance(to: 1.99), [])
        XCTAssertEqual(game.advance(to: 2), [.holdCompleted(note)])
        XCTAssertNil(game.holding)
        XCTAssertEqual(game.release(.left, at: 2.1), [])
        XCTAssertEqual(game.board.completedHolds, 1)
        XCTAssertEqual(game.board.score, 1000 + ScoreBoard.holdPoints)
        XCTAssertEqual(game.board.combo, 1)
    }

    func testReleasingEarlyBreaksTheComboOnly() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.release(.left, at: 1.5), [.holdBroken(note)])
        XCTAssertEqual(game.advance(to: 2.5), [])
        XCTAssertEqual(game.board.brokenHolds, 1)
        XCTAssertEqual(game.board.combo, 0)
        XCTAssertEqual(game.board.score, 1000)
        XCTAssertEqual(game.board.count(of: .miss), 0)
        XCTAssertEqual(game.board.health, ScoreBoard.maximumHealth)
    }

    func testReleasingJustBeforeTheEndStillCounts() {
        let edge = 2 - GameEngine.holdReleaseWindow
        var early = GameEngine(chart: chart)
        _ = early.tap(.left, at: 1)
        XCTAssertEqual(early.release(.left, at: edge - 0.01), [.holdBroken(note)])
        var close = GameEngine(chart: chart)
        _ = close.tap(.left, at: 1)
        XCTAssertEqual(close.release(.left, at: edge + 0.01), [.holdCompleted(note)])
    }

    func testReleaseUsesTheTimingOffset() {
        var game = GameEngine(chart: chart, inputOffset: 0.1)
        _ = game.tap(.left, at: 1.1)
        XCTAssertEqual(game.release(.left, at: 1.9), [.holdBroken(note)])
    }

    func testMovingAwayBreaksTheHold() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.tap(.right, at: 1.4), [.holdBroken(note)])
        XCTAssertEqual(game.lane, .right)
        XCTAssertNil(game.holding)
    }

    func testReleasingAnotherLaneKeepsTheHold() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.release(.center, at: 1.3), [])
        XCTAssertEqual(game.advance(to: 2.2), [.holdCompleted(note)])
    }

    func testMissingTheHeadNeverStartsAHold() {
        var game = GameEngine(chart: chart)
        XCTAssertEqual(game.advance(to: 3), [.judged(note, .miss), .finished(cleared: true)])
        XCTAssertEqual(game.board.completedHolds + game.board.brokenHolds, 0)
    }

    func testTheSongWaitsForAHoldToEnd() {
        var game = GameEngine(chart: Chart(notes: [note], approachTime: 1, duration: 1.5))
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.advance(to: 1.8), [])
        XCTAssertEqual(game.advance(to: 2.1), [.holdCompleted(note), .finished(cleared: true)])
    }

    func testLongFrameGivesTheSameResult() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 1)
        XCTAssertEqual(game.advance(to: 10), [.holdCompleted(note), .finished(cleared: true)])
    }

    func testSceneShrinksTheTailWhileHolding() throws {
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        scene.update(10)
        scene.update(10.99)
        XCTAssertNil(scene.heldTailLength)
        scene.tap(.left, at: 11)
        scene.update(11.2)
        let long = try XCTUnwrap(scene.heldTailLength)
        scene.update(11.8)
        let short = try XCTUnwrap(scene.heldTailLength)
        XCTAssertLessThan(short, long)
        XCTAssertEqual(scene.visibleNoteIDs, [note.id])
        scene.update(12.1)
        XCTAssertNil(scene.heldTailLength)
        XCTAssertTrue(scene.visibleNoteIDs.isEmpty)
    }

    func testSceneRemovesTheNoteWhenReleasedEarly() {
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        scene.update(10)
        scene.update(10.99)
        scene.tap(.left, at: 11)
        scene.release(.left, at: 11.3)
        XCTAssertNil(scene.heldTailLength)
        XCTAssertTrue(scene.visibleNoteIDs.isEmpty)
    }
}

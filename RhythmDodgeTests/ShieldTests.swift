import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class ShieldTests: XCTestCase {
    private let shield = Note(id: 0, kind: .shield, lane: .left, time: 1)
    private let first = Note(id: 1, kind: .obstacle, lane: .left, time: 2)
    private let second = Note(id: 2, kind: .obstacle, lane: .left, time: 3)

    private var chart: Chart {
        Chart(notes: [shield, first, second], approachTime: 1, duration: 5)
    }

    func testShieldBlocksExactlyOneObstacleAndKeepsTheCombo() {
        var game = GameEngine(chart: chart)
        XCTAssertEqual(game.tap(.left, at: 1), [.judged(shield, .perfect)])
        XCTAssertTrue(game.hasShield)
        XCTAssertEqual(game.advance(to: 2.5), [.obstacleBlocked(first)])
        XCTAssertFalse(game.hasShield)
        XCTAssertEqual(game.board.combo, 1)
        XCTAssertEqual(game.board.health, 100)
        XCTAssertEqual(game.board.blockedObstacles, 1)
        XCTAssertEqual(game.advance(to: 3.5), [.obstacleHit(second)])
        XCTAssertEqual(game.board.health, 80)
        XCTAssertEqual(game.board.combo, 0)
    }

    func testMissedShieldGivesNoProtection() {
        var game = GameEngine(chart: chart)
        _ = game.tap(.left, at: 0.5)
        XCTAssertEqual(game.advance(to: 2.5), [.judged(shield, .miss), .obstacleHit(first)])
        XCTAssertFalse(game.hasShield)
    }

    func testShieldsDoNotStack() {
        let notes = [
            shield,
            Note(id: 3, kind: .shield, lane: .left, time: 1.5),
            first,
            second
        ]
        var game = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 5))
        _ = game.tap(.left, at: 1)
        _ = game.tap(.left, at: 1.5)
        _ = game.advance(to: 4)
        XCTAssertEqual(game.board.blockedObstacles, 1)
        XCTAssertEqual(game.board.obstacleHits, 1)
    }

    func testEverySongOffersShields() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let notes = Chart(song: song, difficulty: difficulty).notes
                let hittable = notes.filter { $0.kind.isHittable }.count
                XCTAssertEqual(notes.filter { $0.kind == .shield }.count, hittable / 16, song.id)
                XCTAssertGreaterThan(hittable / 16, 0, song.id)
            }
        }
    }

    func testPlayerShowsTheShieldOnlyWhileItLasts() {
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        scene.update(100)
        XCTAssertFalse(scene.showsShield)
        scene.tap(.left, at: 101)
        XCTAssertTrue(scene.showsShield)
        scene.update(102.5)
        XCTAssertFalse(scene.showsShield)
        XCTAssertFalse(scene.visibleNoteIDs.contains(1))
    }
}

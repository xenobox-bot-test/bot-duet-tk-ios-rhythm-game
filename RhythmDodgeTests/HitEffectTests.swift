import XCTest
@testable import RhythmDodge

@MainActor
final class HitEffectTests: XCTestCase {
    private func scene(
        _ effect: HitEffect,
        tapAt time: TimeInterval = 1,
        reducesMotion: Bool = false
    ) -> GameScene {
        let chart = Chart(
            notes: [Note(id: 0, kind: .beat, lane: .left, time: 1)],
            approachTime: 1,
            duration: 3
        )
        let session = GameSession(chart: chart)
        let scene = GameScene(
            session: session,
            size: CGSize(width: 390, height: 844),
            hitEffect: effect,
            reducesMotion: reducesMotion
        )
        scene.update(100)
        scene.update(100 + time)
        scene.tap(.left, at: 100 + time)
        return scene
    }

    func testEachEffectDrawsItsOwnShape() {
        XCTAssertEqual(scene(.ring).hitPieces, 0)
        XCTAssertEqual(scene(.ring).bursts, 1)
        for effect in [HitEffect.spark, .star, .heart, .petal] {
            let drawn = scene(effect)
            XCTAssertEqual(drawn.hitPieces, effect.pieceCount(for: .perfect), effect.title)
            XCTAssertEqual(drawn.bursts, 0, effect.title)
        }
        XCTAssertEqual(scene(.off).hitPieces, 0)
        XCTAssertEqual(scene(.off).bursts, 0)
    }

    func testPerfectThrowsMorePiecesThanGood() {
        for effect in [HitEffect.spark, .star, .heart, .petal] {
            XCTAssertEqual(scene(effect, tapAt: 1.09).hitPieces, effect.pieceCount(for: .good), effect.title)
            XCTAssertGreaterThan(effect.pieceCount(for: .perfect), effect.pieceCount(for: .good))
            XCTAssertGreaterThan(effect.pieceCount(for: .good), 0)
            XCTAssertEqual(effect.pieceCount(for: .miss), 0)
        }
    }

    func testReducedMotionUsesTheRing() {
        let calm = scene(.spark, reducesMotion: true)
        XCTAssertEqual(calm.hitPieces, 0)
        XCTAssertEqual(calm.bursts, 1)
    }

    func testPiecesSpreadEvenly() {
        for count in [3, 6, 7, 12] {
            let directions = HitEffect.directions(count: count)
            XCTAssertEqual(directions.count, count)
            XCTAssertEqual(directions.reduce(0) { $0 + $1.dx }, 0, accuracy: 0.0001)
            XCTAssertEqual(directions.reduce(0) { $0 + $1.dy }, 0, accuracy: 0.0001)
        }
        let star = HitEffect.starPath(radius: 9).boundingBox
        XCTAssertLessThanOrEqual(star.height, 18)
        XCTAssertGreaterThan(star.height, 15)
    }

    func testPiecesAreSmallAndCentered() {
        for effect in HitEffect.allCases {
            let box = effect.piecePath.boundingBox
            XCTAssertLessThanOrEqual(max(box.width, box.height), 20, effect.title)
            XCTAssertEqual(box.midX, 0, accuracy: 1, effect.title)
            XCTAssertEqual(box.midY, 0, accuracy: 2, effect.title)
        }
    }

    func testOnlyPetalsPointOutward() {
        let up = CGVector(dx: 0, dy: 1)
        XCTAssertEqual(HitEffect.petal.rotation(toward: up), .pi / 2, accuracy: 0.0001)
        XCTAssertEqual(HitEffect.heart.rotation(toward: up), 0)
        XCTAssertEqual(HitEffect.star.rotation(toward: up), 0)
    }

    func testTheEffectIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.hitEffect, .ring)
        settings.hitEffect = .star
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"hitEffect":"smoke"}"#.utf8))
        XCTAssertEqual(unknown.hitEffect, .ring)
    }
}

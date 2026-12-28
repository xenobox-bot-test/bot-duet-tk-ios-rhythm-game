import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerAuraTests: XCTestCase {
    private func makeScene(_ notes: [Note], reducesMotion: Bool = false) -> GameScene {
        let chart = Chart(notes: notes, approachTime: 1, duration: 60, beatDuration: 0.5)
        return GameScene(
            session: GameSession(chart: chart),
            size: CGSize(width: 390, height: 844),
            reducesMotion: reducesMotion
        )
    }

    private func beats(_ count: Int) -> [Note] {
        (0..<count).map { Note(id: $0, kind: .beat, lane: .left, time: Double($0) * 0.5 + 1) }
    }

    func testTheAuraGrowsWithTheMultiplierAndIsLargestInFever() {
        XCTAssertEqual(PlayerAura(multiplier: 1, isFever: false), .hidden)
        let levels = [2, 3, 4].map { PlayerAura(multiplier: $0, isFever: false) } + [PlayerAura(multiplier: 1, isFever: true)]
        for (smaller, larger) in zip(levels, levels.dropFirst()) {
            XCTAssertGreaterThan(larger.radius, smaller.radius)
            XCTAssertGreaterThan(larger.opacity, smaller.opacity)
        }
        XCTAssertLessThanOrEqual(levels.map(\.opacity).max() ?? 1, 1)
        XCTAssertEqual(PlayerAura(multiplier: 4, isFever: true), PlayerAura(multiplier: 1, isFever: true))
    }

    func testTenHitsLightTheAuraAndAMissPutsItOut() {
        let scene = makeScene(beats(10) + [Note(id: 10, kind: .beat, lane: .left, time: 8)])
        scene.update(100)
        XCTAssertNil(scene.auraRadius)
        for index in 0..<10 {
            scene.tap(.left, at: 101 + Double(index) * 0.5)
        }
        scene.update(105.6)
        XCTAssertNotNil(scene.auraRadius)
        scene.update(108.5)
        XCTAssertNil(scene.auraRadius)
    }

    func testTheAuraBeatsWithTheMusicUnlessMotionIsReduced() throws {
        func radii(reducesMotion: Bool) throws -> [CGFloat] {
            let scene = makeScene(beats(10), reducesMotion: reducesMotion)
            scene.update(100)
            for index in 0..<10 {
                scene.tap(.left, at: 101 + Double(index) * 0.5)
            }
            return try [106.0, 106.4].map { time in
                scene.update(time)
                return try XCTUnwrap(scene.auraRadius)
            }
        }
        let moving = try radii(reducesMotion: false)
        XCTAssertGreaterThan(moving[0], moving[1] * 1.1)
        let steady = try radii(reducesMotion: true)
        XCTAssertEqual(steady[0], steady[1], accuracy: 0.001)
    }

    func testFeverChangesTheColor() {
        let scene = makeScene(beats(30))
        scene.update(100)
        var colors: Set<UIColor> = []
        var sawFever = false
        for index in 0..<30 {
            scene.tap(.left, at: 101 + Double(index) * 0.5)
            scene.update(101.1 + Double(index) * 0.5)
            if scene.auraRadius != nil {
                colors.insert(scene.auraColor)
            }
            sawFever = sawFever || (scene.auraRadius ?? 0) >= 84
        }
        XCTAssertTrue(sawFever)
        XCTAssertEqual(colors.count, 2)
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class MoveTrailTests: XCTestCase {
    private func scene(_ trail: MoveTrail, reducesMotion: Bool = false) -> GameScene {
        let chart = Chart(
            notes: [Note(id: 0, kind: .beat, lane: .left, time: 3)],
            approachTime: 1,
            duration: 5
        )
        let scene = GameScene(
            session: GameSession(chart: chart),
            size: CGSize(width: 390, height: 844),
            moveTrail: trail,
            reducesMotion: reducesMotion
        )
        scene.update(100)
        scene.update(100.5)
        scene.tap(.left, at: 100.5)
        return scene
    }

    func testEachTrailLeavesItsOwnPieces() {
        for trail in MoveTrail.allCases {
            XCTAssertEqual(scene(trail).trailPieces, trail.pieceCount, trail.title)
        }
        XCTAssertEqual(MoveTrail.off.pieceCount, 0)
        XCTAssertEqual(scene(.rainbow, reducesMotion: true).trailPieces, 0)
    }

    func testOnlyTheRainbowHasItsOwnColors() throws {
        let hues = try (0..<MoveTrail.rainbow.pieceCount).map { try XCTUnwrap(MoveTrail.rainbow.hue(at: $0)) }
        XCTAssertEqual(Set(hues).count, hues.count)
        XCTAssertTrue(hues.allSatisfy { (0..<1).contains($0) })
        XCTAssertNil(MoveTrail.shadow.hue(at: 0))
        XCTAssertNil(MoveTrail.star.hue(at: 2))
    }

    func testTheTrailIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.moveTrail, .shadow)
        settings.moveTrail = .star
        let data = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: data).moveTrail, .star)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"moveTrail":"smoke"}"#.utf8))
        XCTAssertEqual(unknown.moveTrail, .shadow)
    }
}

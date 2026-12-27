import XCTest
@testable import RhythmDodge

@MainActor
final class HitLineHeightTests: XCTestCase {
    private let size = CGSize(width: 390, height: 844)

    private func makeScene(_ height: HitLineHeight) -> GameScene {
        let chart = Chart(
            notes: [Note(id: 0, kind: .beat, lane: .left, time: 1)],
            approachTime: 1,
            duration: 3
        )
        return GameScene(session: GameSession(chart: chart), size: size, hitLine: height)
    }

    func testHigherLinesStayInTheLowerHalf() {
        let heights = HitLineHeight.allCases.map { FieldLayout(size: size, hitLine: $0).hitLineY }
        XCTAssertEqual(heights, heights.sorted())
        XCTAssertEqual(Set(heights).count, heights.count)
        XCTAssertEqual(heights.first, FieldLayout(size: size).hitLineY)
        XCTAssertLessThan(heights.last ?? size.height, size.height * 0.4)
    }

    func testThePlayerStaysOnTheChosenLineAfterAResize() {
        for height in HitLineHeight.allCases {
            let scene = makeScene(height)
            XCTAssertEqual(scene.playerPosition.y, FieldLayout(size: size, hitLine: height).hitLineY, accuracy: 0.001)
            scene.size = CGSize(width: 600, height: 1000)
            XCTAssertEqual(
                scene.playerPosition.y,
                FieldLayout(size: scene.size, hitLine: height).hitLineY,
                accuracy: 0.001
            )
        }
    }

    func testNotesReachTheChosenLineOnTime() {
        for height in HitLineHeight.allCases {
            let layout = FieldLayout(size: size, hitLine: height)
            XCTAssertEqual(layout.y(progress: 0), layout.spawnY, accuracy: 0.001)
            XCTAssertEqual(layout.y(progress: 1), layout.hitLineY, accuracy: 0.001)
        }
    }

    func testTheHeightIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        settings.hitLine = .highest
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"hitLine":"sky"}"#.utf8))
        XCTAssertEqual(unknown.hitLine, .normal)
    }
}

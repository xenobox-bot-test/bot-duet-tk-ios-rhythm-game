import XCTest
@testable import RhythmDodge

@MainActor
final class PlaySideTests: XCTestCase {
    private let size = CGSize(width: 390, height: 844)

    private func layout(_ side: PlaySide) -> FieldLayout {
        FieldLayout(size: size, side: side)
    }

    func testLanesMoveToTheChosenHand() {
        XCTAssertEqual(layout(.full).minX, 0)
        XCTAssertEqual(layout(.full).laneWidth, 130, accuracy: 0.001)
        XCTAssertEqual(layout(.left).minX, 0)
        XCTAssertLessThan(layout(.left).x(of: .right), layout(.full).x(of: .right))
        XCTAssertGreaterThan(layout(.right).x(of: .left), layout(.full).x(of: .left))
        XCTAssertEqual(layout(.right).minX + layout(.right).width, size.width, accuracy: 0.001)
        for side in PlaySide.allCases {
            XCTAssertEqual(layout(side).midX, layout(side).x(of: .center), accuracy: 0.001)
            XCTAssertEqual(layout(side).hitLineY, layout(.full).hitLineY)
        }
    }

    func testEveryTouchFindsTheNearestLane() {
        for side in PlaySide.allCases {
            let field = layout(side)
            for lane in Lane.allCases {
                XCTAssertEqual(field.lane(atX: field.x(of: lane)), lane)
                XCTAssertEqual(field.lane(atX: field.leadingX(of: lane) + 1), lane)
            }
            XCTAssertEqual(field.lane(atX: 0), .left)
            XCTAssertEqual(field.lane(atX: size.width), .right)
        }
    }

    func testTheSceneKeepsTheSideAfterAResize() {
        for side in PlaySide.allCases {
            let chart = Chart(
                notes: [Note(id: 0, kind: .beat, lane: .left, time: 1)],
                approachTime: 1,
                duration: 3
            )
            let scene = GameScene(session: GameSession(chart: chart), size: size, side: side)
            XCTAssertEqual(scene.playerPosition.x, layout(side).x(of: .center), accuracy: 0.001)
            scene.size = CGSize(width: 600, height: 1000)
            let resized = FieldLayout(size: scene.size, side: side)
            XCTAssertEqual(scene.playerPosition.x, resized.x(of: .center), accuracy: 0.001)
        }
    }

    func testTheSideIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.playSide, .full)
        settings.playSide = .right
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"playSide":"up"}"#.utf8))
        XCTAssertEqual(unknown.playSide, .full)
    }
}

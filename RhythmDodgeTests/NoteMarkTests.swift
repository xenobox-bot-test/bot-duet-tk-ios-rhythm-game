import XCTest
@testable import RhythmDodge

@MainActor
final class NoteMarkTests: XCTestCase {
    func testObstaclesAndShieldsCanBeToldApartWithoutColor() {
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 1.5),
            Note(id: 1, kind: .shield, lane: .center, time: 1.5),
            Note(id: 2, kind: .obstacle, lane: .right, time: 1.5)
        ]
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 5))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(101)
        XCTAssertEqual(scene.visibleNoteIDs, [0, 1, 2])
        XCTAssertFalse(scene.hasMark(onNote: 0))
        XCTAssertTrue(scene.hasMark(onNote: 1))
        XCTAssertTrue(scene.hasMark(onNote: 2))
    }

    func testMarksStayInsideTheirSize() {
        XCTAssertEqual(NoteMark.cross(reach: 12).boundingBox, CGRect(x: -12, y: -12, width: 24, height: 24))
        let shield = NoteMark.shield(radius: 10).boundingBoxOfPath
        XCTAssertEqual(shield.minY, -10, accuracy: 0.01)
        XCTAssertEqual(shield.maxY, 10, accuracy: 0.01)
        XCTAssertLessThanOrEqual(shield.width, 20)
    }
}

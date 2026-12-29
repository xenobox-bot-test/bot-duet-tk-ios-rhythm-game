import XCTest
@testable import RhythmDodge

@MainActor
final class NoteShapeTests: XCTestCase {
    func testEveryShapeIsAboutAsBigAsTheCircle() {
        for shape in NoteShape.allCases {
            let box = shape.path(radius: 20).boundingBoxOfPath
            XCTAssertEqual(box.midX, 0, accuracy: 0.1, shape.title)
            XCTAssertEqual(box.maxY, 20, accuracy: 7.1, shape.title)
            XCTAssertGreaterThanOrEqual(box.width, 38, shape.title)
            XCTAssertLessThanOrEqual(box.width, 52, shape.title)
            XCTAssertTrue(shape.path(radius: 20).contains(.zero), shape.title)
        }
    }

    func testTheShapeDoesNotChangeWhatIsHit() {
        for shape in NoteShape.allCases {
            let note = Note(id: 1, kind: .beat, lane: .left, time: 1.5)
            let session = GameSession(chart: Chart(notes: [note], approachTime: 1, duration: 3))
            let scene = GameScene(session: session, size: CGSize(width: 390, height: 844), noteShape: shape)
            scene.update(100)
            scene.update(101)
            XCTAssertEqual(scene.visibleNoteIDs, [1])
            scene.tap(.left, at: 101.5)
            XCTAssertEqual(session.board.count(of: .perfect), 1)
        }
    }

    func testTheChoiceIsKeptAndUnknownOnesAreIgnored() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.noteShape, .circle)
        settings.noteShape = .star
        let data = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: data).noteShape, .star)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"noteShape":"cube"}"#.utf8))
        XCTAssertEqual(unknown.noteShape, .circle)
    }
}

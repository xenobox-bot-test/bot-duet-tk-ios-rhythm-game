import XCTest
@testable import RhythmDodge

@MainActor
final class NoteSizeTests: XCTestCase {
    private func radius(_ size: NoteSize) throws -> CGFloat {
        let chart = Chart(
            notes: [Note(id: 0, kind: .beat, lane: .left, time: 1)],
            approachTime: 1,
            duration: 3
        )
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 390, height: 844), noteSize: size)
        scene.update(100)
        scene.update(100.5)
        return try XCTUnwrap(scene.radius(ofNote: 0))
    }

    func testLargeNotesAreDrawnLargerButStayInTheirLane() throws {
        let normal = try radius(.normal)
        let large = try radius(.large)
        XCTAssertEqual(large, normal * NoteSize.large.scale, accuracy: 0.5)
        XCTAssertLessThan(large * 1.3, FieldLayout(size: CGSize(width: 390, height: 844)).laneWidth / 2)
    }

    func testTheSizeIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        settings.noteSize = .large
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"noteSize":"huge"}"#.utf8))
        XCTAssertEqual(unknown.noteSize, .normal)
    }
}

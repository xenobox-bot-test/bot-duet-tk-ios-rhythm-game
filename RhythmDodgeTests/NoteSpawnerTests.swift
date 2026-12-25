import XCTest
@testable import RhythmDodge

final class NoteSpawnerTests: XCTestCase {
    private let notes = [
        Note(id: 0, kind: .beat, lane: .left, time: 2),
        Note(id: 1, kind: .obstacle, lane: .center, time: 2.5),
        Note(id: 2, kind: .beat, lane: .right, time: 4)
    ]

    func testNotesAppearOneApproachTimeAhead() {
        var spawner = NoteSpawner(chart: Chart(notes: notes, approachTime: 1.5, duration: 5))
        XCTAssertTrue(spawner.notesDue(at: 0.4).isEmpty)
        XCTAssertEqual(spawner.notesDue(at: 0.5).map(\.id), [0])
        XCTAssertTrue(spawner.notesDue(at: 0.6).isEmpty)
    }

    func testLongFrameSpawnsEverySkippedNote() {
        var spawner = NoteSpawner(chart: Chart(notes: notes, approachTime: 1.5, duration: 5))
        XCTAssertEqual(spawner.notesDue(at: 3).map(\.id), [0, 1, 2])
    }

    func testProgressReachesOneOnTheBeat() {
        let spawner = NoteSpawner(chart: Chart(notes: notes, approachTime: 1.6, duration: 5))
        XCTAssertEqual(spawner.progress(of: notes[0], at: 0.4), 0, accuracy: 0.0001)
        XCTAssertEqual(spawner.progress(of: notes[0], at: 1.2), 0.5, accuracy: 0.0001)
        XCTAssertEqual(spawner.progress(of: notes[0], at: 2), 1, accuracy: 0.0001)
    }
}

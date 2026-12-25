import XCTest
@testable import RhythmDodge

final class NoteTrackTests: XCTestCase {
    private func beat(_ id: Int, _ lane: Lane, _ time: Double) -> Note {
        Note(id: id, kind: .beat, lane: lane, time: time)
    }

    func testHitConsumesOnlyTheMatchingLane() {
        var track = NoteTrack(notes: [beat(0, .left, 1), beat(1, .right, 1)])
        let hit = track.hit(lane: .right, at: 1.02)
        XCTAssertEqual(hit?.note, beat(1, .right, 1))
        XCTAssertEqual(hit?.judgement, .perfect)
        XCTAssertEqual(hit?.offset ?? 0, 0.02, accuracy: 0.0001)
        XCTAssertEqual(track.pending.map(\.id), [0])
    }

    func testEmptyLaneOrEarlyInputKeepsNotes() {
        var track = NoteTrack(notes: [beat(0, .left, 1)])
        XCTAssertNil(track.hit(lane: .center, at: 1))
        XCTAssertNil(track.hit(lane: .left, at: 0.5))
        XCTAssertEqual(track.pending.count, 1)
    }

    func testEarliestNoteWinsWhenWindowsOverlap() {
        var track = NoteTrack(notes: [beat(1, .left, 1.1), beat(0, .left, 1)])
        XCTAssertEqual(track.hit(lane: .left, at: 1.05)?.note.id, 0)
        XCTAssertEqual(track.hit(lane: .left, at: 1.05)?.note.id, 1)
        XCTAssertNil(track.hit(lane: .left, at: 1.05))
    }

    func testRemoveFirstIsSafeOnAnEmptyTrack() {
        var track = NoteTrack(notes: [beat(1, .right, 2), beat(0, .left, 1)])
        track.removeFirst()
        XCTAssertEqual(track.pending.map(\.id), [1])
        track.removeFirst()
        track.removeFirst()
        XCTAssertTrue(track.pending.isEmpty)
    }

    func testObstaclesAreNotHittable() {
        var track = NoteTrack(notes: [Note(id: 0, kind: .obstacle, lane: .left, time: 1)])
        XCTAssertNil(track.hit(lane: .left, at: 1))
        XCTAssertTrue(track.pending.isEmpty)
    }
}

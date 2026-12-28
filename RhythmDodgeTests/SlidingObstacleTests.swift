import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class SlidingObstacleTests: XCTestCase {
    private func sliding(in chart: Chart) -> [Note] {
        chart.notes.filter { $0.origin != nil }
    }

    func testOnlyHarderChartsHaveSlidingObstacles() {
        for song in Song.library {
            XCTAssertTrue(sliding(in: Chart(song: song, difficulty: .easy)).isEmpty)
            XCTAssertTrue(sliding(in: Chart(song: song, difficulty: .normal)).isEmpty)
            XCTAssertFalse(sliding(in: Chart(song: song, difficulty: .master)).isEmpty, song.id)
        }
    }

    func testASlidingObstacleComesAloneFromTheNextLane() throws {
        for song in Song.library {
            for difficulty in [Difficulty.hard, .master] {
                let chart = Chart(song: song, difficulty: difficulty)
                for note in sliding(in: chart) {
                    let origin = try XCTUnwrap(note.origin)
                    XCTAssertEqual(note.kind, .obstacle)
                    XCTAssertEqual(abs(origin.rawValue - note.lane.rawValue), 1)
                    XCTAssertEqual(chart.notes.filter { $0.kind == .obstacle && $0.time == note.time }.count, 1)
                }
            }
        }
    }

    func testTheSlideEndsHalfwayDown() {
        let note = Note(id: 0, kind: .obstacle, lane: .right, time: 2, origin: .center)
        XCTAssertEqual(note.lanePosition(at: 0), 1)
        XCTAssertEqual(note.lanePosition(at: 0.325), 1.5, accuracy: 0.001)
        XCTAssertEqual(note.lanePosition(at: 0.5), 2)
        XCTAssertEqual(note.lanePosition(at: 1.2), 2)
        XCTAssertEqual(Note(id: 0, kind: .obstacle, lane: .right, time: 2).lanePosition(at: 0), 2)
    }

    func testChangedChartsKeepTheSlide() throws {
        let chart = Chart(song: Song.library[0], difficulty: .master)
        let note = try XCTUnwrap(sliding(in: chart).first)
        let mirrored = try XCTUnwrap(chart.mirrored().notes.first { $0.id == note.id })
        XCTAssertEqual(mirrored.origin, note.origin?.mirrored)
        let faster = try XCTUnwrap(chart.played(at: 1.25).notes.first { $0.id == note.id })
        XCTAssertEqual(faster.origin, note.origin)
        XCTAssertFalse(sliding(in: Endless.chart(for: Endless.song(seed: 5))).isEmpty)
    }

    func testTheObstacleMovesAcrossTheFieldAndOnlyItsLastLaneCounts() throws {
        for reducesMotion in [false, true] {
            let note = Note(id: 4, kind: .obstacle, lane: .right, time: 2, origin: .center)
            let session = GameSession(chart: Chart(notes: [note], approachTime: 1, duration: 5))
            let scene = GameScene(session: session, size: CGSize(width: 300, height: 600), reducesMotion: reducesMotion)
            scene.update(100)
            scene.update(101.05)
            XCTAssertEqual(try XCTUnwrap(scene.position(ofNote: 4)).x, reducesMotion ? 250 : 150, accuracy: 0.5)
            scene.update(101.6)
            XCTAssertEqual(try XCTUnwrap(scene.position(ofNote: 4)).x, 250, accuracy: 0.5)
            scene.update(102.5)
            XCTAssertEqual(session.board.mistakes, 0)
        }
    }
}

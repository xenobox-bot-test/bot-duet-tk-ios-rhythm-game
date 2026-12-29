import CoreGraphics
import XCTest
@testable import RhythmDodge

@MainActor
final class LongWallTests: XCTestCase {
    private let wall = Note(id: 0, kind: .obstacle, lane: .left, time: 2, hold: 1)

    private func makeEngine() -> GameEngine {
        GameEngine(chart: Chart(notes: [wall], approachTime: 1, duration: 5))
    }

    func testALongWallIsNotAHold() {
        XCTAssertTrue(wall.isLongWall)
        XCTAssertFalse(wall.isHold)
        XCTAssertFalse(Note(id: 0, kind: .beat, lane: .left, time: 2, hold: 1).isLongWall)
        XCTAssertFalse(Note(id: 0, kind: .obstacle, lane: .left, time: 2).isLongWall)
    }

    func testEnteringHurtsUntilTheWallHasPassed() {
        for (time, isHit) in [(1.8, true), (2.5, true), (3.05, true), (3.1, false)] {
            var engine = makeEngine()
            _ = engine.tap(.left, at: time)
            _ = engine.advance(to: 5)
            XCTAssertEqual(engine.board.obstacleHits, isHit ? 1 : 0, "\(time)")
            XCTAssertEqual(engine.phase, .cleared, "\(time)")
        }
    }

    func testStayingOutIsSafe() {
        var engine = makeEngine()
        XCTAssertTrue(engine.advance(to: 3).isEmpty)
        XCTAssertEqual(engine.advance(to: 3.2), [.obstacleDodged(wall)])
    }

    func testLongWallsLeaveRoomForTheNotesBesideThem() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let name = "\(song.id)-\(difficulty.rawValue)"
                let notes = Chart(song: song, difficulty: difficulty).notes
                let walls = notes.filter(\.isLongWall)
                if difficulty == .easy {
                    XCTAssertTrue(walls.isEmpty, name)
                }
                for wall in walls {
                    XCTAssertGreaterThanOrEqual(wall.hold, Chart.shortestLongWall - 0.001, name)
                    let start = wall.time - Chart.longWallStart
                    let end = wall.endTime + Chart.longWallEnd
                    let beside = notes.filter { $0.id != wall.id && $0.time >= start - 0.001 && $0.time <= end + 0.001 }
                    XCTAssertFalse(beside.contains { $0.lane == wall.lane || $0.origin == wall.lane }, name)
                    XCTAssertGreaterThanOrEqual(beside.filter(\.kind.isHittable).count, Chart.longWallNotes, name)
                }
            }
        }
        XCTAssertTrue(Song.library.contains { Chart(song: $0, difficulty: .normal).notes.contains(where: \.isLongWall) })
    }

    func testChangedChartsKeepTheLength() throws {
        let song = try XCTUnwrap(Song.library.first { $0.id == "red-wave" })
        let chart = Chart(song: song, difficulty: .normal)
        let wall = try XCTUnwrap(chart.notes.first(where: \.isLongWall))
        XCTAssertEqual(chart.mirrored().notes.first { $0.id == wall.id }?.hold, wall.hold)
        let slower = try XCTUnwrap(chart.played(at: 0.5).notes.first { $0.id == wall.id })
        XCTAssertEqual(slower.hold, wall.hold * 2, accuracy: 0.0001)
        XCTAssertFalse(chart.focused(on: .left).notes.contains(where: \.isLongWall))
    }

    func testTheAutoPlayerStepsOutOfALongWall() {
        let chart = Chart(
            notes: [
                Note(id: 0, kind: .beat, lane: .left, time: 1),
                Note(id: 1, kind: .obstacle, lane: .left, time: 2, hold: 1),
                Note(id: 2, kind: .beat, lane: .left, time: 3.5)
            ],
            approachTime: 1,
            duration: 5
        )
        var engine = GameEngine(chart: chart)
        for move in AutoPlayer(chart: chart).moves {
            _ = engine.tap(move.lane, at: move.time)
        }
        _ = engine.advance(to: 5)
        XCTAssertEqual(engine.board.obstacleHits, 0)
        XCTAssertEqual(engine.board.count(of: .perfect), 2)
    }

    func testTheHintComesAfterTheOthers() {
        let chart = Chart(notes: [wall], approachTime: 1, duration: 5)
        XCTAssertEqual(FirstHint.next(for: chart, shown: [:]), .longWall)
        XCTAssertNil(FirstHint.next(for: chart, shown: [FirstHint.longWall.rawValue: FirstHint.showLimit]))
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class ResultTimelineTests: XCTestCase {
    func testTimelineKeepsHitsAndMissesInOrder() {
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 1),
            Note(id: 1, kind: .beat, lane: .left, time: 2),
            Note(id: 2, kind: .beat, lane: .left, time: 3)
        ]
        var game = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 5))
        _ = game.tap(.left, at: 1.1)
        _ = game.advance(to: 2.5)
        _ = game.tap(.left, at: 2.98)
        let timeline = game.board.timeline
        XCTAssertEqual(timeline.map(\.time), [1, 2, 3])
        XCTAssertEqual(timeline.map(\.judgement), [.good, .miss, .perfect])
        XCTAssertEqual(timeline[0].offset ?? 0, 0.1, accuracy: 0.0001)
        XCTAssertNil(timeline[1].offset)
        XCTAssertEqual(timeline[2].offset ?? 0, -0.02, accuracy: 0.0001)
    }

    func testObstaclesStayOutOfTheTimeline() {
        let block = Note(id: 0, kind: .obstacle, lane: .center, time: 1)
        var game = GameEngine(chart: Chart(notes: [block], approachTime: 1, duration: 2))
        _ = game.advance(to: 2)
        XCTAssertTrue(game.board.timeline.isEmpty)
    }

    func testShareTextNamesTheSongScoreAndRank() {
        var board = ScoreBoard()
        for _ in 0..<3 {
            board.record(.perfect, offset: 0)
        }
        let result = GameResult(song: Song.library[0], difficulty: .hard, cleared: true, board: board)
        XCTAssertTrue(result.shareText.contains("네온 런(어려움)"))
        XCTAssertTrue(result.shareText.contains(3000.formatted()))
        XCTAssertTrue(result.shareText.contains("S등급"))
    }
}

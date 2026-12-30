import XCTest
@testable import RhythmDodge

@MainActor
final class FeverSpotTests: XCTestCase {
    private func chart(_ times: [TimeInterval]) -> Chart {
        let notes = times.enumerated().map { Note(id: $0.offset, kind: .beat, lane: .center, time: $0.element) }
        return Chart(notes: notes, approachTime: 1, duration: 100)
    }

    private func beats(from start: TimeInterval, count: Int, every gap: TimeInterval) -> [TimeInterval] {
        (0..<count).map { (index: Int) -> TimeInterval in
            start + TimeInterval(index) * gap
        }
    }

    private var busyAtForty: [TimeInterval] {
        var times = beats(from: 1, count: 24, every: 1)
        times += beats(from: 40, count: 16, every: 0.5)
        times += beats(from: 70, count: 3, every: 2)
        return times
    }

    func testTheBusiestPartAfterTheGaugeFillsIsChosen() {
        XCTAssertEqual(FeverSpot.bestStart(in: chart(busyAtForty)), 40)
        var busyAtFirst = beats(from: 1, count: 20, every: 0.2)
        busyAtFirst += beats(from: 30, count: 6, every: 1)
        XCTAssertEqual(FeverSpot.bestStart(in: chart(busyAtFirst)), 30)
        XCTAssertNil(FeverSpot.bestStart(in: chart(beats(from: 0, count: 20, every: 1))))
    }

    func testEverySongHasASpot() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                XCTAssertNotNil(FeverSpot.bestStart(in: chart), "\(song.title) \(difficulty.title)")
            }
        }
    }

    func testTheSpotIsShownOnlyWhenTheFeverIsSaved() {
        let busy = chart(busyAtForty)
        XCTAssertNil(GameSession(chart: busy).feverSpot)
        XCTAssertEqual(GameSession(chart: busy, rules: GameRules(savesFever: true)).feverSpot, 0.4)
        XCTAssertNil(GameSession(chart: busy, rules: GameRules(savesFever: true), endlessBest: 0).feverSpot)
    }

    func testThePointsWonByTheFeverAreCounted() {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect, at: 0) }
        XCTAssertEqual(board.feverPoints, 0)
        board.record(.perfect, at: 7)
        XCTAssertEqual(board.feverPoints, 3000)
        board.recordCloseDodge(at: 7.5)
        XCTAssertEqual(board.feverPoints, 3000 + ScoreBoard.closeDodgePoints)
        board.record(.perfect, at: 9)
        XCTAssertEqual(board.feverPoints, 3000 + ScoreBoard.closeDodgePoints)
    }
}

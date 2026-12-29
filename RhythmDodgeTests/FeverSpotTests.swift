import XCTest
@testable import RhythmDodge

@MainActor
final class FeverSpotTests: XCTestCase {
    private func chart(_ times: [TimeInterval]) -> Chart {
        let notes = times.enumerated().map { Note(id: $0.offset, kind: .beat, lane: .center, time: $0.element) }
        return Chart(notes: notes, approachTime: 1, duration: 100)
    }

    private var busyAtForty: [TimeInterval] {
        (0..<24).map { 1 + Double($0) } + (0..<16).map { 40 + Double($0) * 0.5 } + [70, 72, 74]
    }

    func testTheBusiestPartAfterTheGaugeFillsIsChosen() {
        XCTAssertEqual(FeverSpot.bestStart(in: chart(busyAtForty)), 40)
        let busyAtFirst = (0..<20).map { 1 + Double($0) * 0.2 } + (0..<6).map { 30 + Double($0) }
        XCTAssertEqual(FeverSpot.bestStart(in: chart(busyAtFirst)), 30)
        XCTAssertNil(FeverSpot.bestStart(in: chart((0..<20).map { Double($0) })))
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

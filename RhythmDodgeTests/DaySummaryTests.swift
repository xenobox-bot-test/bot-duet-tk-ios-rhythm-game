import XCTest
@testable import RhythmDodge

final class DaySummaryTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func date(day: Int) -> Date {
        Date(timeIntervalSince1970: Double(day) * 86_400 + 43_200)
    }

    private func result(perfects: Int, misses: Int) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
    }

    func testTodayIsComparedWithTheLastDayPlayed() throws {
        var stats = PlayerStats()
        XCTAssertNil(stats.daySummary(on: date(day: 0), calendar: calendar))
        stats.remember(result(perfects: 7, misses: 3), on: date(day: 0), calendar: calendar)
        let first = try XCTUnwrap(stats.daySummary(on: date(day: 0), calendar: calendar))
        XCTAssertNil(first.changeText)
        XCTAssertFalse(first.isBetter)
        XCTAssertNil(stats.daySummary(on: date(day: 5), calendar: calendar))
        stats.remember(result(perfects: 8, misses: 2), on: date(day: 5), calendar: calendar)
        stats.remember(result(perfects: 10, misses: 0), on: date(day: 5), calendar: calendar)
        let second = try XCTUnwrap(stats.daySummary(on: date(day: 5), calendar: calendar))
        XCTAssertEqual(second.today.plays, 2)
        XCTAssertEqual(second.today.accuracy, 0.9, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(second.previous).accuracy, 0.7, accuracy: 0.0001)
        XCTAssertTrue(second.isBetter)
        XCTAssertTrue(second.text.contains("2판"))
        XCTAssertTrue(try XCTUnwrap(second.changeText).contains("20.0%p 올랐어요"))
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.daySummary(on: date(day: 5), calendar: calendar), second)
    }

    func testALowerOrSimilarDayIsTold() throws {
        var stats = PlayerStats()
        stats.remember(result(perfects: 9, misses: 1), on: date(day: 0), calendar: calendar)
        stats.remember(result(perfects: 5, misses: 5), on: date(day: 1), calendar: calendar)
        let lower = try XCTUnwrap(stats.daySummary(on: date(day: 1), calendar: calendar))
        XCTAssertTrue(try XCTUnwrap(lower.changeText).contains("낮아요"))
        stats.remember(result(perfects: 5, misses: 5), on: date(day: 2), calendar: calendar)
        let similar = try XCTUnwrap(stats.daySummary(on: date(day: 2), calendar: calendar))
        XCTAssertTrue(try XCTUnwrap(similar.changeText).contains("비슷"))
        XCTAssertFalse(similar.isBetter)
    }
}

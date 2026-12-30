import XCTest
@testable import RhythmDodge

final class DayPartTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func date(hour: Int) -> Date {
        Date(timeIntervalSince1970: Double(hour) * 3_600)
    }

    private func result(perfects: Int, misses: Int) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
    }

    func testTheDayHasFourParts() {
        let parts = [0, 5, 6, 11, 12, 17, 18, 23].map { DayPart(date: date(hour: $0), calendar: calendar) }
        XCTAssertEqual(parts, [.dawn, .dawn, .morning, .morning, .afternoon, .afternoon, .evening, .evening])
    }

    func testTheBestPartOfTheDayIsNamed() throws {
        var stats = PlayerStats()
        XCTAssertNil(stats.dayRhythm)
        for _ in 0..<DayPart.shownPlays {
            stats.remember(result(perfects: 3, misses: 1), on: date(hour: 9), calendar: calendar)
        }
        XCTAssertNil(stats.dayRhythm)
        for _ in 0..<DayPart.shownPlays {
            stats.remember(result(perfects: 9, misses: 1), on: date(hour: 21), calendar: calendar)
        }
        stats.remember(result(perfects: 1, misses: 0), on: date(hour: 1), calendar: calendar)
        let rhythm = try XCTUnwrap(stats.dayRhythm)
        XCTAssertEqual(rhythm.parts.map(\.part), [.morning, .evening])
        XCTAssertEqual(rhythm.parts[0].accuracy, 0.75, accuracy: 0.0001)
        XCTAssertEqual(rhythm.parts[1].accuracy, 0.9, accuracy: 0.0001)
        XCTAssertEqual(rhythm.text, "저녁에 가장 잘 쳐요")
        let saved = try JSONDecoder().decode(PlayerStats.self, from: JSONEncoder().encode(stats))
        XCTAssertEqual(saved.dayRhythm, rhythm)
    }

    func testCloseAveragesAreCalledTheSame() throws {
        let plays = ["morning": 4, "evening": 4]
        let rhythm = try XCTUnwrap(DayRhythm(plays: plays, totals: ["morning": 3.6, "evening": 3.62]))
        XCTAssertTrue(rhythm.text.contains("비슷"))
        XCTAssertNil(DayRhythm(plays: ["morning": 4, "evening": 2], totals: ["morning": 3.6, "evening": 1.8]))
    }
}

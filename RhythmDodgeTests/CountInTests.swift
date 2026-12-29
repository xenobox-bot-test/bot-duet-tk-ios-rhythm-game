import XCTest
@testable import RhythmDodge

@MainActor
final class CountInTests: XCTestCase {
    func testTheLastThreeBeatsBeforeTheFirstNoteAreCounted() throws {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .normal)
            let countIn = CountIn(chart: chart)
            let first = try XCTUnwrap(countIn.firstHit)
            let beat = song.beatDuration
            XCTAssertNil(countIn.number(at: first - 3.1 * beat), song.title)
            XCTAssertEqual(
                [3, 2.5, 2, 1.5, 1, 0.5].map { countIn.number(at: first - $0 * beat) },
                [3, 3, 2, 2, 1, 1],
                song.title
            )
            XCTAssertNil(countIn.number(at: first), song.title)
            XCTAssertGreaterThanOrEqual(first, 3 * beat, song.title)
        }
    }

    func testPracticeCountsToTheFirstNoteOfTheSection() throws {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let countIn = CountIn(chart: chart, startTime: chart.duration / 2)
        XCTAssertGreaterThanOrEqual(try XCTUnwrap(countIn.firstHit), chart.duration / 2)
        XCTAssertNil(CountIn(chart: chart, startTime: chart.duration + 1).firstHit)
        XCTAssertNil(CountIn(chart: chart, startTime: chart.duration + 1).number(at: 0))
    }

    func testTheSessionShowsTheNumberUntilTheFirstNote() throws {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let first = try XCTUnwrap(CountIn(chart: chart).firstHit)
        let session = GameSession(chart: chart, autoPlays: true)
        _ = session.frame(at: 0)
        XCTAssertNil(session.countInNumber)
        _ = session.frame(at: first - 1.5 * chart.beatDuration)
        XCTAssertEqual(session.countInNumber, 2)
        _ = session.frame(at: first + 0.01)
        XCTAssertNil(session.countInNumber)
    }

    func testCountingInIsOnUntilItIsTurnedOff() throws {
        XCTAssertTrue(GameSettings().countsIn)
        var settings = GameSettings()
        settings.countsIn = false
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings)).countsIn)
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).countsIn)
    }
}

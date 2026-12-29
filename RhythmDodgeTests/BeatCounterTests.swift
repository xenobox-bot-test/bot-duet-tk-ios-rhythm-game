import XCTest
@testable import RhythmDodge

final class BeatCounterTests: XCTestCase {
    func testEachBeatIsReachedOnce() {
        var counter = BeatCounter(beatDuration: 0.4)
        let reached = (0...100).filter { counter.reachesNewBeat(at: Double($0) / 50) }
        XCTAssertEqual(reached, [20, 40, 60, 80, 100])
    }

    func testASlowFrameCountsAsOneBeat() {
        var counter = BeatCounter(beatDuration: 0.5)
        XCTAssertTrue(counter.reachesNewBeat(at: 2.1))
        XCTAssertFalse(counter.reachesNewBeat(at: 2.2))
        XCTAssertFalse(counter.reachesNewBeat(at: 1))
        XCTAssertTrue(counter.reachesNewBeat(at: 2.5))
    }

    func testAStartInTheMiddleDoesNotRepeatPastBeats() {
        var counter = BeatCounter(beatDuration: 0.5, startTime: 7.25)
        XCTAssertFalse(counter.reachesNewBeat(at: 7.3))
        XCTAssertTrue(counter.reachesNewBeat(at: 7.5))
    }

    func testAChartWithoutABeatStaysSilent() {
        var counter = BeatCounter(beatDuration: 0)
        XCTAssertFalse(counter.reachesNewBeat(at: 5))
    }

    func testTheSettingIsOffAtFirstAndIsSaved() throws {
        var settings = GameSettings()
        XCTAssertFalse(settings.vibratesOnBeats)
        XCTAssertFalse(settings.ticksOnBeats)
        settings.vibratesOnBeats = true
        settings.ticksOnBeats = true
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let empty = try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8))
        XCTAssertFalse(empty.vibratesOnBeats)
        XCTAssertFalse(empty.ticksOnBeats)
    }
}

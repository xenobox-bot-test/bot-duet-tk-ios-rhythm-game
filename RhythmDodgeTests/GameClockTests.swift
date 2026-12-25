import XCTest
@testable import RhythmDodge

final class GameClockTests: XCTestCase {
    func testElapsedStartsFromOrigin() {
        var clock = GameClock()
        XCTAssertEqual(clock.elapsed(at: 50), 0)
        clock.start(at: 100)
        XCTAssertEqual(clock.elapsed(at: 101.5), 1.5)
        XCTAssertEqual(clock.elapsed(at: 99), 0)
    }

    func testPausedTimeIsNotCounted() {
        var clock = GameClock()
        clock.start(at: 100)
        clock.pause(at: 102)
        XCTAssertEqual(clock.elapsed(at: 110), 2)
        clock.pause(at: 105)
        clock.resume(at: 112)
        XCTAssertFalse(clock.isPaused)
        XCTAssertEqual(clock.elapsed(at: 113), 3)
    }

    func testResumeWithoutPauseChangesNothing() {
        var clock = GameClock()
        clock.resume(at: 5)
        XCTAssertFalse(clock.isStarted)
        clock.start(at: 10)
        clock.resume(at: 20)
        XCTAssertEqual(clock.elapsed(at: 21), 11)
    }
}

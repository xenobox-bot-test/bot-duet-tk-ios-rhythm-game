import XCTest
@testable import RhythmDodge

final class PlayStateTests: XCTestCase {
    private func runningState() -> PlayState {
        var state = PlayState()
        _ = state.start()
        return state
    }

    func testStartsOnlyOnce() {
        var state = PlayState()
        XCTAssertFalse(state.acceptsInput)
        XCTAssertTrue(state.start())
        XCTAssertTrue(state.acceptsInput)
        XCTAssertFalse(state.start())
    }

    func testCannotPauseBeforeStartOrAfterFinish() {
        var state = PlayState()
        XCTAssertFalse(state.pause())
        state = runningState()
        XCTAssertTrue(state.finish())
        XCTAssertFalse(state.pause())
        XCTAssertFalse(state.resume(at: 1))
        XCTAssertEqual(state.phase, .finished)
    }

    func testResumeCountsDownBeforeRunning() {
        var state = runningState()
        XCTAssertTrue(state.pause())
        XCTAssertFalse(state.pause())
        XCTAssertTrue(state.resume(at: 10))
        XCTAssertFalse(state.acceptsInput)
        XCTAssertEqual(state.countdown(at: 10), 3)
        XCTAssertEqual(state.countdown(at: 11.5), 2)
        XCTAssertEqual(state.countdown(at: 12.9), 1)
        XCTAssertFalse(state.completeResume(at: 12.9))
        XCTAssertTrue(state.completeResume(at: 13))
        XCTAssertNil(state.countdown(at: 13))
        XCTAssertTrue(state.acceptsInput)
    }

    func testPauseDuringCountdownReturnsToPaused() {
        var state = runningState()
        _ = state.pause()
        _ = state.resume(at: 10)
        XCTAssertTrue(state.pause())
        XCTAssertEqual(state.phase, .paused)
        XCTAssertFalse(state.completeResume(at: 20))
    }

    func testCannotFinishWhilePaused() {
        var state = runningState()
        _ = state.pause()
        XCTAssertFalse(state.finish())
    }
}

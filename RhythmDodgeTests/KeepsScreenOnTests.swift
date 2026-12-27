import XCTest
@testable import RhythmDodge

@MainActor
final class KeepsScreenOnTests: XCTestCase {
    func testTheScreenStaysOnOnlyWhileASongPlays() throws {
        let flow = AppFlow()
        XCTAssertFalse(flow.keepsScreenOn)
        flow.watchDemo()
        XCTAssertTrue(flow.keepsScreenOn)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        _ = session.frame(at: 0)
        XCTAssertTrue(flow.keepsScreenOn)
        session.pause()
        XCTAssertFalse(flow.keepsScreenOn)
        session.resume()
        XCTAssertTrue(flow.keepsScreenOn)
        flow.showSelection()
        XCTAssertFalse(flow.keepsScreenOn)
    }

    func testAFinishedSongLetsTheScreenSleep() {
        var state = PlayState()
        XCTAssertTrue(state.start())
        XCTAssertTrue(state.keepsScreenOn)
        XCTAssertTrue(state.finish())
        XCTAssertFalse(state.keepsScreenOn)
    }
}

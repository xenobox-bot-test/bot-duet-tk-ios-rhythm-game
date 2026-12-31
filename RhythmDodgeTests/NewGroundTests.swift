import XCTest
@testable import RhythmDodge

@MainActor
final class NewGroundTests: XCTestCase {
    private func scene(reachedBefore: Double?) -> GameScene {
        let chart = Chart(notes: [], approachTime: 1, duration: 100)
        let session = GameSession(
            chart: chart,
            intro: GameSession.Intro(title: "곡", detail: "보통"),
            reachedBefore: reachedBefore
        )
        return GameScene(session: session, size: CGSize(width: 300, height: 600))
    }

    func testItIsEnteredOnceJustPastTheFarthestPoint() {
        XCTAssertFalse(NewGround.isEntered(from: 20, to: 40.5, reachedBefore: 0.4, duration: 100))
        XCTAssertTrue(NewGround.isEntered(from: 40.5, to: 41.5, reachedBefore: 0.4, duration: 100))
        XCTAssertFalse(NewGround.isEntered(from: 41.5, to: 42, reachedBefore: 0.4, duration: 100))
    }

    func testThereIsNoneWithoutARecordOrAtTheVeryEnd() {
        XCTAssertFalse(NewGround.isEntered(from: 0, to: 100, reachedBefore: nil, duration: 100))
        XCTAssertFalse(NewGround.isEntered(from: 0, to: 100, reachedBefore: 0.99, duration: 100))
        XCTAssertFalse(NewGround.isEntered(from: 0, to: 0, reachedBefore: 0.4, duration: 0))
    }

    func testTheSceneSaysSoWhenAnUnclearedSongGoesFurther() {
        let tried = scene(reachedBefore: 0.2)
        let fresh = scene(reachedBefore: nil)
        for time in [100.0, 120] {
            tried.update(time)
            fresh.update(time)
        }
        XCTAssertNil(tried.shownNewGround)
        tried.update(122)
        fresh.update(122)
        XCTAssertEqual(tried.shownNewGround, "여기부터는 처음이에요!")
        XCTAssertNil(fresh.shownNewGround)
        XCTAssertLessThanOrEqual(tried.bannerWidths.max() ?? 0, tried.size.width * 0.91)
    }
}

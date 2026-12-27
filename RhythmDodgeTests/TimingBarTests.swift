import XCTest
@testable import RhythmDodge

@MainActor
final class TimingBarTests: XCTestCase {
    private let chart = Chart(
        notes: [
            Note(id: 0, kind: .beat, lane: .left, time: 1),
            Note(id: 1, kind: .beat, lane: .left, time: 2),
            Note(id: 2, kind: .beat, lane: .left, time: 3)
        ],
        approachTime: 1,
        duration: 5
    )

    func testEarlyHitsGoLeftAndLateHitsGoRight() throws {
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        scene.update(100)
        XCTAssertEqual(scene.timingTicks, [])
        scene.tap(.left, at: 100.94)
        scene.tap(.left, at: 102)
        scene.tap(.left, at: 103.06)
        let ticks = try XCTUnwrap(scene.timingTicks)
        XCTAssertEqual(ticks.count, 3)
        XCTAssertEqual(ticks[0], -37.5, accuracy: 0.1)
        XCTAssertEqual(ticks[1], 0, accuracy: 0.1)
        XCTAssertEqual(ticks[2], 37.5, accuracy: 0.1)
    }

    func testMissesLeaveNoMarkAndTheBarCanBeHidden() {
        let scene = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(101.5)
        XCTAssertEqual(scene.timingTicks, [])
        let hidden = GameScene(
            session: GameSession(chart: chart),
            size: CGSize(width: 300, height: 600),
            showsTimingBar: false
        )
        hidden.update(100)
        hidden.tap(.left, at: 101)
        XCTAssertNil(hidden.timingTicks)
    }

    func testOnlyTheLatestMarksStayInsideTheBar() {
        let bar = TimingBar()
        bar.resize(to: 200)
        (0..<TimingBar.tickLimit + 3).forEach { bar.add(offset: Double($0) * 0.05, color: .white) }
        XCTAssertEqual(bar.tickPositions.count, TimingBar.tickLimit)
        XCTAssertEqual(bar.tickPositions.max(), 100)
        bar.resize(to: 100)
        XCTAssertEqual(bar.tickPositions, [])
    }
}

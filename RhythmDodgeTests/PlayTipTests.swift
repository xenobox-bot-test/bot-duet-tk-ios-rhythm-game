import XCTest
@testable import RhythmDodge

final class PlayTipTests: XCTestCase {
    private func board(
        misses: Int = 0,
        obstacles: Int = 0,
        brokenHolds: Int = 0,
        early: Int = 0,
        late: Int = 0
    ) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<20).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<early).forEach { _ in board.record(.good, offset: -0.08) }
        (0..<late).forEach { _ in board.record(.good, offset: 0.08) }
        (0..<misses).forEach { _ in board.record(.miss) }
        (0..<brokenHolds).forEach { _ in board.recordHold(completed: false) }
        (0..<obstacles).forEach { _ in board.recordObstacleHit() }
        return board
    }

    func testAGoodGameNeedsNoTip() {
        XCTAssertNil(PlayTip.best(for: board()))
        XCTAssertNil(PlayTip.best(for: board(misses: 1)))
        XCTAssertNil(PlayTip.best(for: board(early: 6, late: 6)))
    }

    func testTheTipIsAboutTheBiggestLoss() {
        XCTAssertEqual(PlayTip.best(for: board(obstacles: 1)), .dodge)
        XCTAssertEqual(PlayTip.best(for: board(misses: 5, obstacles: 1)), .hit)
        XCTAssertEqual(PlayTip.best(for: board(misses: 1, brokenHolds: 2)), .hold)
        XCTAssertEqual(PlayTip.best(for: board(early: 9, late: 2)), .slower)
        XCTAssertEqual(PlayTip.best(for: board(early: 2, late: 9)), .faster)
        XCTAssertEqual(Set(PlayTip.allCases.map(\.text)).count, PlayTip.allCases.count)
    }

    func testATipChangesOnlyTheSettingItTalksAbout() {
        let settings = GameSettings()
        var expected = settings
        expected.warnsBySound = true
        XCTAssertEqual(PlayTip.dodge.fix(in: settings)?.settings, expected)
        expected = settings
        expected.noteSpeed = .fast
        XCTAssertEqual(PlayTip.hit.fix(in: settings)?.settings, expected)
        expected = settings
        expected.showsTimingRing = true
        XCTAssertEqual(PlayTip.slower.fix(in: settings)?.settings, expected)
        expected = settings
        expected.ticksOnBeats = true
        XCTAssertEqual(PlayTip.faster.fix(in: settings)?.settings, expected)
        XCTAssertNil(PlayTip.hold.fix(in: settings))
    }

    func testATipHasNoButtonWhenItWouldChangeNothing() {
        var settings = GameSettings()
        settings.warnsBySound = true
        settings.noteSpeed = .fastest
        settings.showsTimingRing = true
        settings.ticksOnBeats = true
        for tip in PlayTip.allCases {
            XCTAssertNil(tip.fix(in: settings))
        }
        settings = GameSettings()
        settings.playsEffects = false
        settings.hidesNotes = true
        XCTAssertNil(PlayTip.dodge.fix(in: settings))
        XCTAssertNil(PlayTip.slower.fix(in: settings))
        XCTAssertNil(PlayTip.faster.fix(in: settings))
    }

    func testEachNoteSpeedLeadsToTheNextOne() {
        XCTAssertEqual(NoteSpeed.slow.next, .normal)
        XCTAssertEqual(NoteSpeed.normal.next, .fast)
        XCTAssertEqual(NoteSpeed.fast.next, .fastest)
        XCTAssertNil(NoteSpeed.fastest.next)
    }
}

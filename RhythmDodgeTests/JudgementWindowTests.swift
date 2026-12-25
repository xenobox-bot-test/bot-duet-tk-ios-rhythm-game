import XCTest
@testable import RhythmDodge

final class JudgementWindowTests: XCTestCase {
    private let window = JudgementWindow(perfect: 0.05, good: 0.12)

    func testExactInputIsPerfect() {
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 1), .perfect)
    }

    func testWindowEdgesAreInclusive() {
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 0.95), .perfect)
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 1.05), .perfect)
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 0.88), .good)
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 1.12), .good)
    }

    func testJustOutsidePerfectIsGood() {
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 0.949), .good)
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 1.051), .good)
    }

    func testTooEarlyIsIgnoredAndTooLateIsMiss() {
        XCTAssertNil(window.judgement(noteTime: 1, inputTime: 0.879))
        XCTAssertEqual(window.judgement(noteTime: 1, inputTime: 1.121), .miss)
    }

    func testExpiryStartsAfterGoodWindow() {
        XCTAssertFalse(window.isExpired(noteTime: 1, at: 0))
        XCTAssertFalse(window.isExpired(noteTime: 1, at: 1.12))
        XCTAssertTrue(window.isExpired(noteTime: 1, at: 1.13))
    }
}

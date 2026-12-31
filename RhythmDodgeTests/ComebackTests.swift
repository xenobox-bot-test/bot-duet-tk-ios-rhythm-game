import XCTest
@testable import RhythmDodge

final class ComebackTests: XCTestCase {
    func testAFirstComboIsNotAComeback() {
        var comeback = Comeback()
        for combo in 1...60 {
            XCTAssertFalse(comeback.reaches(from: combo - 1, to: combo))
        }
    }

    func testOnlyALongLostComboCounts() {
        var comeback = Comeback()
        XCTAssertFalse(comeback.reaches(from: Comeback.goal - 1, to: 0))
        XCTAssertFalse(comeback.reaches(from: Comeback.goal - 1, to: Comeback.goal))
        XCTAssertFalse(comeback.reaches(from: Comeback.goal, to: 0))
        XCTAssertEqual(comeback.lost, Comeback.goal)
        XCTAssertFalse(comeback.reaches(from: 5, to: 0))
        XCTAssertTrue(comeback.reaches(from: Comeback.goal - 1, to: Comeback.goal))
        XCTAssertNil(comeback.lost)
        XCTAssertFalse(comeback.reaches(from: Comeback.goal, to: Comeback.goal + 1))
    }

    func testEveryLostComboCanBeWonBack() {
        var comeback = Comeback()
        var count = 0
        for _ in 0..<3 {
            _ = comeback.reaches(from: 30, to: 0)
            count += (1...30).filter { comeback.reaches(from: $0 - 1, to: $0) }.count
        }
        XCTAssertEqual(count, 3)
    }
}

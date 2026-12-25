import XCTest
@testable import RhythmDodge

final class LaneTests: XCTestCase {
    func testMovesToNeighbour() {
        XCTAssertEqual(Lane.center.moved(by: -1), .left)
        XCTAssertEqual(Lane.center.moved(by: 1), .right)
    }

    func testStaysInsideTheField() {
        XCTAssertEqual(Lane.left.moved(by: -1), .left)
        XCTAssertEqual(Lane.right.moved(by: 5), .right)
    }
}

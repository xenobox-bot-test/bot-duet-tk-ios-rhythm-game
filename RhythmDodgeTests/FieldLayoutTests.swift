import XCTest
@testable import RhythmDodge

final class FieldLayoutTests: XCTestCase {
    private let layout = FieldLayout(size: CGSize(width: 300, height: 600))

    func testLaneCentersMapBackToTheirLane() {
        for lane in Lane.allCases {
            XCTAssertEqual(layout.lane(atX: layout.x(of: lane)), lane)
        }
    }

    func testTouchesOutsideTheFieldUseTheNearestLane() {
        XCTAssertEqual(layout.lane(atX: -20), .left)
        XCTAssertEqual(layout.lane(atX: 300), .right)
        XCTAssertEqual(layout.lane(atX: 900), .right)
    }

    func testEmptyFieldFallsBackToCenter() {
        XCTAssertEqual(FieldLayout(size: .zero).lane(atX: 10), .center)
    }

    func testNotesTravelFromSpawnToHitLine() {
        XCTAssertEqual(layout.y(progress: 0), layout.spawnY, accuracy: 0.001)
        XCTAssertEqual(layout.y(progress: 1), layout.hitLineY, accuracy: 0.001)
        XCTAssertLessThan(layout.y(progress: 1.2), layout.hitLineY)
    }
}

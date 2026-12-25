import XCTest
@testable import RhythmDodge

final class ThreatTests: XCTestCase {
    private let wall = Note(id: 0, kind: .obstacle, lane: .left, time: 10)
    private var contact: TimeInterval { 10 - GameEngine.obstacleHalfWidth }

    func testTheWarningGrowsUntilContactAndEndsAfterIt() {
        XCTAssertEqual(Threat.level(of: [wall], in: .left, at: contact - Threat.warningTime), 0, accuracy: 0.001)
        XCTAssertEqual(Threat.level(of: [wall], in: .left, at: contact - Threat.warningTime / 2), 0.5, accuracy: 0.001)
        XCTAssertEqual(Threat.level(of: [wall], in: .left, at: 10), 1)
        XCTAssertEqual(Threat.level(of: [wall], in: .left, at: 10 + GameEngine.obstacleHalfWidth), 0)
    }

    func testOnlyObstaclesInTheLaneWarn() {
        let beat = Note(id: 1, kind: .beat, lane: .center, time: 10)
        XCTAssertEqual(Threat.level(of: [wall, beat], in: .center, at: contact), 0)
        XCTAssertEqual(Threat.level(of: [Note](), in: .left, at: contact), 0)
    }

    func testTheNearestObstacleDecides() {
        let later = Note(id: 2, kind: .obstacle, lane: .left, time: 10.3)
        XCTAssertEqual(Threat.level(of: [later, wall], in: .left, at: contact), 1)
    }
}

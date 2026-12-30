import XCTest
@testable import RhythmDodge

final class DisplaySampleTests: XCTestCase {
    func testNotesComeDownToTheLine() throws {
        let early = DisplaySample(at: 0.9, speed: .normal)
        let late = DisplaySample(at: 1.4, speed: .normal)
        let first = try XCTUnwrap(early.items.first { $0.note.id == 3 })
        let second = try XCTUnwrap(late.items.first { $0.note.id == 3 })
        XCTAssertLessThan(first.progress, second.progress)
        XCTAssertTrue(early.items.allSatisfy { (0...1).contains($0.progress) })
        XCTAssertFalse(late.items.contains { $0.note.id == 0 })
    }

    func testFasterNotesAreFartherApart() {
        let slow = DisplaySample(at: 1, speed: .slow)
        let fast = DisplaySample(at: 1, speed: .fastest)
        XCTAssertGreaterThan(slow.items.count, fast.items.count)
    }

    func testTheSampleRepeatsWithoutAGap() {
        XCTAssertEqual(DisplaySample(at: 0.5, speed: .normal), DisplaySample(at: 4.5, speed: .normal))
        for step in 0..<80 {
            let sample = DisplaySample(at: Double(step) * 0.05, speed: .normal)
            XCTAssertFalse(sample.items.isEmpty)
            XCTAssertFalse(sample.lines.isEmpty)
        }
    }

    func testTheStillPictureShowsEachKind() {
        let sample = DisplaySample(at: DisplaySample.still, speed: .normal)
        XCTAssertTrue(sample.items.contains { $0.note.kind == .beat && !$0.isOffbeat })
        XCTAssertTrue(sample.items.contains { $0.note.kind == .obstacle })
        XCTAssertTrue(sample.items.contains { $0.note.kind == .shield })
    }
}

import XCTest
@testable import RhythmDodge

final class ChartDensityTests: XCTestCase {
    private func note(_ id: Int, _ time: TimeInterval, _ kind: Note.Kind = .beat) -> Note {
        Note(id: id, kind: kind, lane: .left, time: time)
    }

    func testTheBusiestPartIsTheHighest() {
        let notes = [note(0, 1), note(1, 12.1), note(2, 12.5), note(3, 12.8, .obstacle), note(4, 23)]
        let density = ChartDensity(chart: Chart(notes: notes, approachTime: 1, duration: 24))
        XCTAssertEqual(density.levels.count, ChartDensity.parts)
        XCTAssertEqual(density.levels[12], 1)
        XCTAssertEqual(density.levels[1], 0.4, accuracy: 0.0001)
        XCTAssertEqual(density.levels[0], 0)
        XCTAssertEqual(density.busiestPercent, 52)
        XCTAssertEqual(density.text, "가장 바쁜 곳은 곡의 52%쯤이에요")
    }

    func testANoteAtTheVeryEndStaysInTheLastPart() {
        let density = ChartDensity(chart: Chart(notes: [note(0, 24)], approachTime: 1, duration: 24))
        XCTAssertEqual(density.levels.last, 1)
    }

    func testAnEmptyChartIsFlat() {
        let density = ChartDensity(chart: Chart(notes: [], approachTime: 1, duration: 0))
        XCTAssertEqual(density.levels, Array(repeating: 0, count: ChartDensity.parts))
        XCTAssertNil(density.busiestPercent)
        XCTAssertEqual(density.text, "노트가 없어요")
    }

    func testEverySongHasQuietAndBusyParts() {
        for song in Song.library {
            let density = ChartDensity(chart: Chart(song: song, difficulty: .hard))
            XCTAssertGreaterThan(Set(density.levels).count, 2, song.id)
            XCTAssertEqual(density.levels.max(), 1, song.id)
        }
    }
}

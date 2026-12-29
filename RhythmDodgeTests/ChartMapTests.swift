import XCTest
@testable import RhythmDodge

final class ChartMapTests: XCTestCase {
    func testNotesAreSplitIntoTenSecondParts() {
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 2),
            Note(id: 1, kind: .beat, lane: .right, time: 9.8, hold: 1.5),
            Note(id: 2, kind: .obstacle, lane: .center, time: 15),
            Note(id: 3, kind: .heart, lane: .left, time: 24)
        ]
        let map = ChartMap(chart: Chart(notes: notes, approachTime: 1, duration: 26))
        XCTAssertEqual(map.parts.map(\.start), [0, 10, 20])
        XCTAssertEqual(map.parts.map(\.hits), [2, 0, 1])
        XCTAssertEqual(map.parts.map(\.obstacles), [0, 1, 0])
        XCTAssertEqual(map.parts[0].notes.map(\.id), [0, 1])
        XCTAssertEqual(map.parts[1].notes.map(\.id), [1, 2])
        XCTAssertEqual(map.parts[1].offset(of: 15), 0.5, accuracy: 0.0001)
        XCTAssertEqual(map.parts[1].offset(of: 9.8), -0.02, accuracy: 0.0001)
        XCTAssertTrue(map.parts[2].summary.contains("노트 1개, 장애물 0개"))
    }

    func testEveryNoteOfEverySongIsCountedOnce() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                let map = ChartMap(chart: chart)
                let counted = map.parts.reduce(0) { $0 + $1.hits + $1.obstacles }
                XCTAssertEqual(counted, chart.notes.count, song.title)
            }
        }
    }

    func testAnEmptyChartHasNoParts() {
        XCTAssertTrue(ChartMap(chart: Chart(notes: [], approachTime: 1, duration: 5)).parts.isEmpty)
    }
}

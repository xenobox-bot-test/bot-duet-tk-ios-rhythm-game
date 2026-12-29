import XCTest
@testable import RhythmDodge

final class NoteGuideTests: XCTestCase {
    private func shows(_ guide: NoteGuide, in chart: Chart) -> Bool {
        let walls = Dictionary(grouping: chart.notes.filter { $0.kind == .obstacle }, by: \.time)
        return switch guide {
        case .beat, .heart, .shield, .bolt, .wall: chart.notes.contains { $0.kind == guide.kind }
        case .hold: chart.notes.contains { $0.isHold }
        case .longWall: chart.notes.contains { $0.isLongWall }
        case .slide: chart.notes.contains { $0.origin != nil }
        case .doubleWall: walls.contains { $0.value.count > 1 }
        }
    }

    func testEachThingAppearsFromTheDifficultyTheGuideNames() {
        for difficulty in Difficulty.allCases {
            let charts = Song.library.map { Chart(song: $0, difficulty: difficulty) }
            for guide in NoteGuide.allCases {
                let order = Difficulty.allCases
                let isExpected = order.firstIndex(of: difficulty)! >= order.firstIndex(of: guide.easiest)!
                XCTAssertEqual(charts.contains { shows(guide, in: $0) }, isExpected, "\(guide) \(difficulty)")
            }
        }
    }

    func testEveryKindOfNoteIsExplained() {
        let kinds = Set(Song.library.flatMap { Chart(song: $0, difficulty: .master).notes.map(\.kind) })
        XCTAssertEqual(Set(NoteGuide.allCases.map(\.kind)), kinds)
    }

    func testTheTextUsesTheRealNumbers() {
        XCTAssertEqual(NoteGuide.heart.text, "치면 체력이 15 돌아와요.")
        XCTAssertEqual(NoteGuide.bolt.text, "치면 피버 게이지가 많이 차고, 피버 중이면 2초 더 이어져요.")
        XCTAssertEqual(NoteGuide.slide.difficultyText, "어려움부터")
        XCTAssertNil(NoteGuide.beat.difficultyText)
    }

    func testTitlesAndTextsAreAllDifferent() {
        XCTAssertEqual(Set(NoteGuide.allCases.map(\.title)).count, NoteGuide.allCases.count)
        XCTAssertEqual(Set(NoteGuide.allCases.map(\.text)).count, NoteGuide.allCases.count)
    }
}

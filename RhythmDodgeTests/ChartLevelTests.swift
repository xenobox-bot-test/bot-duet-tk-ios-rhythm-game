import XCTest
@testable import RhythmDodge

@MainActor
final class ChartLevelTests: XCTestCase {
    private func chart(gap: TimeInterval, approachTime: TimeInterval = 1, kind: Note.Kind = .beat) -> Chart {
        Chart(
            notes: (0..<20).map { Note(id: $0, kind: kind, lane: .left, time: Double($0) * gap + 1) },
            approachTime: approachTime,
            duration: 60
        )
    }

    func testDenserAndFasterChartsAreHarder() {
        XCTAssertGreaterThan(chart(gap: 0.25).level, chart(gap: 0.5).level)
        XCTAssertGreaterThan(chart(gap: 0.25, approachTime: 0.8).level, chart(gap: 0.25, approachTime: 2).level)
        XCTAssertGreaterThan(chart(gap: 0.25).level, chart(gap: 0.25, kind: .obstacle).level)
        XCTAssertEqual(Chart(notes: [], approachTime: 1, duration: 3).level, 1)
    }

    func testEverySongGetsHarderWithTheDifficulty() {
        for song in Song.library {
            let levels = Difficulty.allCases.map { Chart(song: song, difficulty: $0).level }
            for (easier, harder) in zip(levels, levels.dropFirst()) {
                XCTAssertLessThanOrEqual(easier, harder, "\(song.title) \(levels)")
            }
            XCTAssertLessThan(levels[0], levels[2], "\(song.title) \(levels)")
            XCTAssertTrue(levels.allSatisfy { (1...20).contains($0) }, "\(song.title) \(levels)")
        }
    }

    func testSongsDifferFromEachOther() {
        for difficulty in [Difficulty.normal, .hard, .master] {
            XCTAssertGreaterThan(Set(Song.library.map { Chart(song: $0, difficulty: difficulty).level }).count, 2)
        }
    }

    func testTheListCanStartWithTheEasiestOrTheHardestSong() {
        let flow = AppFlow()
        let level = { (song: Song) in flow.level(of: song) }
        let easiest = SongOrder.easiest.sorted(Song.library, isCleared: { _ in false }, level: level)
        XCTAssertEqual(easiest.map(level), easiest.map(level).sorted())
        let hardest = SongOrder.hardest.sorted(Song.library, isCleared: { _ in false }, level: level)
        XCTAssertEqual(hardest, easiest.reversed())
    }

    func testTheListFollowsTheChosenDifficulty() throws {
        let flow = AppFlow()
        let song = Song.library[4]
        let chosen = flow.difficulty
        defer { flow.difficulty = chosen }
        flow.difficulty = .easy
        let easy = flow.level(of: song)
        flow.difficulty = .master
        XCTAssertGreaterThan(flow.level(of: song), easy)
        XCTAssertGreaterThanOrEqual(flow.level(of: try XCTUnwrap(song.turbo)), flow.level(of: song))
        flow.difficulty = .easy
        XCTAssertEqual(flow.level(of: song), easy)
    }
}

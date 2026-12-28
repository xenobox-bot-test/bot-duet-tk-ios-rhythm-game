import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class BeatLineTests: XCTestCase {
    private func chart(_ index: Int, _ difficulty: Difficulty = .normal) -> Chart {
        Chart(song: Song.library[index], difficulty: difficulty)
    }

    func testLinesFollowTheBeatAndBrightenAtEachBar() throws {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .hard)
            let lines = chart.beatLines(at: 12 * song.beatDuration - 0.0005)
            XCTAssertEqual(try XCTUnwrap(lines.first).progress, 1, accuracy: 0.001, song.id)
            XCTAssertTrue(lines[0].isBarStart, song.id)
            XCTAssertFalse(lines[1].isBarStart, song.id)
            XCTAssertTrue(lines.allSatisfy { (-0.001...1.001).contains($0.progress) }, song.id)
            let gap = lines[0].progress - lines[1].progress
            XCTAssertEqual(gap, song.beatDuration / chart.approachTime, accuracy: 0.001, song.id)
        }
    }

    func testANoteOnTheBeatSitsOnItsLine() throws {
        let chart = self.chart(0)
        let note = try XCTUnwrap(chart.notes.first)
        let time = note.time - 0.5
        let progress = 1 - (note.time - time) / chart.approachTime
        XCTAssertTrue(chart.beatLines(at: time).contains { abs($0.progress - progress) < 0.001 })
    }

    func testChangedChartsKeepTheirBars() {
        let chart = self.chart(9)
        XCTAssertEqual(chart.beatsPerBar, 3)
        for changed in [chart.mirrored(), chart.paced(by: .fast), chart.played(at: 0.75), chart.section(from: 5)] {
            XCTAssertEqual(changed.beatsPerBar, 3)
        }
        XCTAssertEqual(chart.beatLines(at: chart.duration + 1), [])
        XCTAssertEqual(Chart(notes: [], approachTime: 1, duration: 5).beatLines(at: 1), [])
        XCTAssertNil(Endless.chart(for: Endless.song(seed: 1)).beatsPerBar)
    }

    func testTheSettingHidesTheLines() {
        for isShown in [true, false] {
            let scene = GameScene(
                session: GameSession(chart: chart(0)),
                size: CGSize(width: 300, height: 600),
                showsBeatLines: isShown
            )
            scene.update(100)
            scene.update(101)
            let first = scene.beatLineHeights
            XCTAssertEqual(first.isEmpty, !isShown)
            scene.update(101.1)
            XCTAssertEqual(scene.beatLineHeights.isEmpty, !isShown)
            XCTAssertEqual(scene.beatLineHeights == first, !isShown)
        }
        XCTAssertTrue(GameSettings().showsBeatLines)
    }
}

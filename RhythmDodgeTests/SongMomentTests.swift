import XCTest
@testable import RhythmDodge

@MainActor
final class SongMomentTests: XCTestCase {
    private func scene(duration: TimeInterval, intro: GameSession.Intro?, notes: [Note] = []) -> GameScene {
        let chart = Chart(notes: notes, approachTime: 1, duration: duration)
        return GameScene(session: GameSession(chart: chart, intro: intro), size: CGSize(width: 300, height: 600))
    }

    func testEachMomentIsPassedOnce() {
        XCTAssertNil(SongMoment.passed(from: 28, to: 29.9, duration: 60))
        XCTAssertEqual(SongMoment.passed(from: 29.9, to: 30, duration: 60), .halfway)
        XCTAssertNil(SongMoment.passed(from: 30, to: 30.1, duration: 60))
        XCTAssertEqual(SongMoment.passed(from: 49.9, to: 50.1, duration: 60), .finalStretch)
        XCTAssertNil(SongMoment.passed(from: 50.1, to: 60, duration: 60))
    }

    func testShortSongsHaveNoMoments() {
        XCTAssertNil(SongMoment.passed(from: 0, to: 20, duration: 20))
        XCTAssertNotNil(SongMoment.passed(from: 0, to: 30, duration: 30))
    }

    func testTheSceneCheersInASongButNotInPractice() {
        let song = scene(duration: 60, intro: GameSession.Intro(title: "곡", detail: "보통"))
        let practice = scene(duration: 60, intro: nil)
        for time in [100.0, 129] {
            song.update(time)
            practice.update(time)
        }
        XCTAssertNil(song.shownMoment)
        song.update(131)
        practice.update(131)
        XCTAssertEqual(song.shownMoment, "절반 왔어요!")
        XCTAssertNil(practice.shownMoment)
    }

    func testASongWithoutAMistakeSaysSo() {
        let notes = [Note(id: 0, kind: .beat, lane: .left, time: 2)]
        let clean = scene(duration: 60, intro: GameSession.Intro(title: "곡", detail: "보통"), notes: notes)
        let missed = scene(duration: 60, intro: GameSession.Intro(title: "곡", detail: "보통"), notes: notes)
        for time in [100.0, 102] {
            clean.update(time)
            missed.update(time)
        }
        clean.tap(.left, at: 102)
        for time in [129.0, 131] {
            clean.update(time)
            missed.update(time)
        }
        XCTAssertEqual(clean.shownMoment, "절반까지 실수 없어요!")
        XCTAssertEqual(missed.shownMoment, "절반 왔어요!")
        XCTAssertLessThanOrEqual(clean.bannerWidths.max() ?? 0, clean.size.width * 0.91)
        XCTAssertEqual(SongMoment.finalStretch.text(isFlawless: true), "실수 없이 마지막 10초!")
    }
}

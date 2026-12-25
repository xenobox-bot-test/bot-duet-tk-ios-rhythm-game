import XCTest
@testable import RhythmDodge

@MainActor
final class SongIntroTests: XCTestCase {
    func testTheIntroIsGoneBeforeTheFirstNoteOfEverySong() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let first = Chart(song: song, difficulty: difficulty).notes.first?.time ?? 0
                XCTAssertGreaterThan(first, GameSession.Intro.duration, "\(song.id) \(difficulty)")
            }
        }
    }

    func testTheSongIsNamedAtTheStart() {
        let flow = AppFlow()
        flow.select(Song.library[4])
        flow.difficulty = .hard
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.intro, GameSession.Intro(title: "별빛 폭풍", detail: "어려움 · 148 BPM"))
        _ = session.frame(at: 10)
        _ = session.frame(at: 11)
        XCTAssertNotNil(session.intro)
        session.pause()
        _ = session.frame(at: 60)
        XCTAssertNotNil(session.intro)
        session.resume()
        _ = session.frame(at: 63)
        _ = session.frame(at: 64)
        XCTAssertNil(session.intro)
        flow.showSelection()
    }

    func testPracticeHasNoIntro() {
        let flow = AppFlow()
        flow.startPractice()
        guard case .practice(let practice) = flow.screen else {
            return XCTFail("expected practice")
        }
        XCTAssertNil(practice.session.intro)
        flow.showSelection()
    }
}

import XCTest
@testable import RhythmDodge

@MainActor
final class PracticeTests: XCTestCase {
    private func play(_ session: GameSession) {
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
    }

    func testEveryStageCanBePassed() {
        for stage in PracticeStage.allCases {
            let session = GameSession(chart: stage.chart, autoPlays: true)
            play(session)
            XCTAssertEqual(session.phase, .cleared, stage.title)
            XCTAssertTrue(stage.isPassed(with: session.board), stage.title)
        }
    }

    func testDoingNothingNeverPassesOrEndsAStageEarly() {
        for stage in PracticeStage.allCases {
            let session = GameSession(chart: stage.chart)
            play(session)
            XCTAssertEqual(session.phase, .cleared, stage.title)
            XCTAssertFalse(stage.isPassed(with: session.board), stage.title)
        }
    }

    func testPassingEveryStageCompletesThePractice() {
        let practice = Practice { GameSession(chart: $0, autoPlays: true) }
        for stage in PracticeStage.allCases {
            XCTAssertEqual(practice.stage, stage)
            XCTAssertEqual(practice.status, .playing)
            play(practice.session)
            practice.finishStage()
        }
        XCTAssertEqual(practice.status, .completed)
    }

    func testFailedStageIsRepeatedWithAFreshSession() {
        let practice = Practice { GameSession(chart: $0) }
        let first = practice.session
        play(first)
        practice.finishStage()
        XCTAssertEqual(practice.stage, .hit)
        XCTAssertEqual(practice.status, .retrying)
        XCTAssertFalse(practice.session === first)
        XCTAssertEqual(practice.session.board, ScoreBoard())
    }

    func testEachGuideCanBePractisedOnItsOwn() {
        for guide in NoteGuide.allCases {
            let practice = Practice(guide: guide) { GameSession(chart: $0, autoPlays: true) }
            XCTAssertEqual(practice.title, "연습 · \(guide.title)")
            XCTAssertEqual(practice.text, guide.text)
            XCTAssertTrue(practice.session.chart.notes.contains { $0.kind == guide.kind }, guide.title)
            play(practice.session)
            practice.finishStage()
            XCTAssertEqual(practice.status, .completed, guide.title)
            practice.restartStage()
            XCTAssertEqual(practice.status, .playing, guide.title)
            XCTAssertEqual(practice.session.board, ScoreBoard(), guide.title)
        }
    }

    func testDoingNothingDoesNotPassAGuide() {
        for guide in NoteGuide.allCases {
            let practice = Practice(guide: guide) { GameSession(chart: $0) }
            play(practice.session)
            practice.finishStage()
            XCTAssertEqual(practice.status, .retrying, guide.title)
        }
    }

    func testFlowMovesFromPracticeToAnEasySong() {
        let flow = AppFlow()
        flow.startPractice()
        guard case .practice = flow.screen else {
            return XCTFail("expected practice")
        }
        flow.startFirstSong()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.chart, Chart(song: Song.library[0], difficulty: .easy))
    }
}

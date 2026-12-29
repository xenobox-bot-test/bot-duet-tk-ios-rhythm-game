import XCTest
@testable import RhythmDodge

@MainActor
final class JudgementTextTests: XCTestCase {
    private func shown(_ text: JudgementText, tapAt time: TimeInterval) -> String? {
        let chart = Chart(
            notes: [Note(id: 0, kind: .beat, lane: .left, time: 1)],
            approachTime: 1,
            duration: 3
        )
        let scene = GameScene(
            session: GameSession(chart: chart),
            size: CGSize(width: 390, height: 844),
            judgementText: text
        )
        scene.update(100)
        scene.update(100 + time)
        scene.tap(.left, at: 100 + time)
        XCTAssertFalse(scene.visibleNoteIDs.contains(0))
        return scene.shownJudgement
    }

    func testTheChosenWordsAreShown() {
        XCTAssertEqual(shown(.all, tapAt: 1), "PERFECT")
        XCTAssertEqual(shown(.all, tapAt: 1.09), "GOOD")
        XCTAssertNil(shown(.notPerfect, tapAt: 1))
        XCTAssertEqual(shown(.notPerfect, tapAt: 1.09), "GOOD")
        XCTAssertNil(shown(.off, tapAt: 1))
        XCTAssertNil(shown(.off, tapAt: 1.09))
    }

    func testOnlyOffHidesAMiss() {
        XCTAssertEqual(JudgementText.allCases.filter { $0.shows(.miss) }, [.all, .notPerfect])
    }

    func testTheChoiceIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        XCTAssertEqual(settings.judgementText, .all)
        settings.judgementText = .notPerfect
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"judgementText":"loud"}"#.utf8))
        XCTAssertEqual(unknown.judgementText, .all)
    }
}

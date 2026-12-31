import XCTest
@testable import RhythmDodge

@MainActor
final class FirstClearTests: XCTestCase {
    private func firstClear(of song: Song = Song.library[0], plays: Int) -> GameResult {
        var result = GameResult(song: song, difficulty: .hard, cleared: true, board: ScoreBoard())
        result.isFirstClear = true
        result.songPlays = plays
        return result
    }

    func testTheTextNamesThePlay() {
        XCTAssertEqual(firstClear(plays: 1).firstClearText, "이 곡을 첫 판에 바로 깼어요!")
        XCTAssertEqual(firstClear(plays: 12).firstClearText, "\(Difficulty.hard.title) 첫 클리어! 이 곡 12번째 판이에요")
    }

    func testTheSharedCardSaysItToo() {
        XCTAssertTrue(firstClear(plays: 1).cardDetail.hasSuffix("\n첫 판에 클리어"))
        var again = firstClear(plays: 12)
        XCTAssertTrue(again.cardDetail.hasSuffix("\n첫 클리어"))
        again.challenges = [.hidden]
        XCTAssertTrue(again.cardDetail.hasSuffix("\n첫 클리어 · 노트 숨기기"))
        again.isFirstClear = false
        XCTAssertTrue(again.cardDetail.hasSuffix("\n노트 숨기기"))
    }

    func testPracticeEndlessAndDailySongsSayNothing() {
        var practice = firstClear(plays: 3)
        practice.isUnranked = true
        XCTAssertNil(practice.firstClearText)
        var section = firstClear(plays: 3)
        section.isSection = true
        XCTAssertNil(section.firstClearText)
        var endless = firstClear(plays: 3)
        endless.survivedSeconds = 40
        XCTAssertNil(endless.firstClearText)
        var other = Song.library[0]
        other.id = "somewhere-else"
        XCTAssertNil(firstClear(of: other, plays: 3).firstClearText)
    }

    func testTheFlowMarksOnlyTheFirstClear() throws {
        let name = "first-clear-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.select(Song.library[0])
        var seen: [Bool] = []
        for cleared in [false, true, true] {
            flow.start()
            flow.finish(cleared: cleared)
            guard case .result(let result) = flow.screen else {
                return XCTFail("expected a result")
            }
            seen.append(result.firstClearText != nil)
            XCTAssertEqual(result.songPlays, seen.count)
        }
        XCTAssertEqual(seen, [false, true, false])
        flow.showSelection()
    }
}

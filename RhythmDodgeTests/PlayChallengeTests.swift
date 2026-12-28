import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class PlayChallengeTests: XCTestCase {
    private func finished(with change: (inout GameSettings) -> Void) throws -> GameResult {
        let name = "challenge-\(UUID().uuidString)"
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
        change(&flow.settings)
        flow.difficulty = .easy
        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    func testTheResultTellsHowTheSongWasPlayed() throws {
        XCTAssertEqual(try finished { _ in }.challenges, [])
        XCTAssertEqual(try finished { $0.hidesNotes = true }.challenges, [.hidden])
        let all = try finished {
            $0.hidesNotes = true
            $0.shufflesNotes = true
            $0.endsOnMistake = true
        }
        XCTAssertEqual(all.challenges, [.hidden, .shuffled, .oneMistake])
        XCTAssertTrue(all.shareText.contains("(쉬움 · 노트 숨기기 · 노트 섞기 · 한 번 틀리면 끝)"))
        XCTAssertTrue(all.cardDetail.hasSuffix("\n노트 숨기기 · 노트 섞기 · 한 번 틀리면 끝"))
    }

    func testPracticeWithoutFailingHasNoChallenge() throws {
        let practice = try finished {
            $0.hidesNotes = true
            $0.neverFails = true
        }
        XCTAssertEqual(practice.challenges, [])
        XCTAssertTrue(practice.cardDetail.hasSuffix("\n실패 없이 하기"))
    }

    func testAnUnfinishedChallengeAlsoShowsHowFarItWent() {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        var result = GameResult(song: Song.library[0], difficulty: .hard, cleared: false, board: board, progress: 0.42)
        result.challenges = [.hidden]
        XCTAssertTrue(result.cardDetail.hasSuffix("\n노트 숨기기 · 곡의 42%까지"))
        XCTAssertNil(PlayChallenge.text(for: []))
    }
}

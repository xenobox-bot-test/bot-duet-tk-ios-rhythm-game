import XCTest
@testable import RhythmDodge

@MainActor
final class ShareStripTests: XCTestCase {
    func testTheStripFollowsTheSong() {
        let judgements = Array(repeating: Judgement.perfect, count: 40)
            + Array(repeating: .good, count: 10)
            + Array(repeating: .miss, count: 30)
        XCTAssertEqual(ShareStrip.blocks(for: judgements, progress: 1), "🟩🟩🟩🟩🟥🟥🟥🟥")
        let mixed = (0..<80).map { $0 % 10 == 0 ? Judgement.miss : .perfect }
        XCTAssertEqual(ShareStrip.blocks(for: mixed, progress: 1), "🟨🟨🟨🟨🟨🟨🟨🟨")
    }

    func testAFailureLeavesTheRestEmpty() {
        let judgements = Array(repeating: Judgement.perfect, count: 20)
        XCTAssertEqual(ShareStrip.blocks(for: judgements, progress: 0.5), "🟩🟩🟩🟩⬜⬜⬜⬜")
        XCTAssertEqual(ShareStrip.blocks(for: judgements, progress: 0.51), "🟩🟩🟩🟩🟩⬜⬜⬜")
        XCTAssertEqual(ShareStrip.blocks(for: [.miss], progress: 0.9), "🟥⬜⬜⬜⬜⬜⬜⬜")
        XCTAssertEqual(ShareStrip.blocks(for: [], progress: 0), "⬜⬜⬜⬜⬜⬜⬜⬜")
    }

    func testOnlyTheDailyChallengeIsSharedWithAStrip() throws {
        var parts = DateComponents(year: 2027, month: 1, day: 6, hour: 12)
        parts.timeZone = DailyChallenge.calendar.timeZone
        let daily = DailyChallenge(date: try XCTUnwrap(DailyChallenge.calendar.date(from: parts)))
        var board = ScoreBoard()
        (0..<16).forEach { _ in board.record(.perfect, offset: 0) }
        let shared = GameResult(song: daily.song, difficulty: daily.difficulty, cleared: true, board: board).shareText
        XCTAssertTrue(shared.hasSuffix("\n1월 6일 🟩🟩🟩🟩🟩🟩🟩🟩"), shared)
        var unranked = GameResult(song: daily.song, difficulty: daily.difficulty, cleared: true, board: board)
        unranked.isUnranked = true
        XCTAssertFalse(unranked.shareText.contains("🟩"))
        let usual = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board).shareText
        XCTAssertFalse(usual.contains("🟩"))
    }
}

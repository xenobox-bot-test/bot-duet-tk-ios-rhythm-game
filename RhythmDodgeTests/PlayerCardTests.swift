import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerCardTests: XCTestCase {
    private func played(clears: Int) -> PlayerStats {
        var stats = PlayerStats()
        var board = ScoreBoard()
        (0..<12).forEach { _ in board.record(.perfect, offset: 0) }
        for _ in 0..<clears {
            stats.add(GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: board), seconds: 30)
        }
        return stats
    }

    func testTheSummaryHoldsTheLevelAndTheMainRecords() {
        let stats = played(clears: 3)
        let summary = PlayerSummary(stats: stats, progress: PlayerProgress(clears: 3))
        XCTAssertEqual(summary.level, PlayerLevel(stats: stats))
        XCTAssertEqual(summary.items.map(\.title), ["클리어", "풀콤보", "최대 콤보", "업적"])
        XCTAssertEqual(summary.items.map(\.value), ["3번", "3번", "12", "2/\(Achievement.allCases.count)"])
        XCTAssertTrue(summary.shareText.hasPrefix("Rhythm Dodge \(summary.level.text) · 클리어 3번"))
    }

    func testTheCardIsDrawnForEveryShapeAndColor() throws {
        let summary = PlayerSummary(stats: played(clears: 1), progress: PlayerProgress())
        for skin in PlayerSkin.allCases {
            let image = try XCTUnwrap(PlayerCard.image(for: summary, skin: skin, tint: .white, scale: 1))
            XCTAssertEqual(image.size, PlayerCard.size)
        }
        let cards = try PlayerTint.allCases.map { tint in
            try XCTUnwrap(PlayerCard.image(for: summary, skin: .arrow, tint: tint, scale: 1)?.pngData())
        }
        XCTAssertEqual(Set(cards).count, PlayerTint.allCases.count)
    }

    func testABetterPlayerGetsADifferentCard() throws {
        let cards = try [1, 40].map { clears in
            let summary = PlayerSummary(stats: played(clears: clears), progress: PlayerProgress())
            return try XCTUnwrap(PlayerCard.image(for: summary, skin: .star, tint: .white, scale: 1)?.pngData())
        }
        XCTAssertNotEqual(cards[0], cards[1])
    }
}

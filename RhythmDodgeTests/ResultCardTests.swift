import XCTest
@testable import RhythmDodge

@MainActor
final class ResultCardTests: XCTestCase {
    private func result(perfects: Int, misses: Int = 0, cleared: Bool = true, progress: Double = 1) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        return GameResult(
            song: Song.library[0],
            difficulty: .hard,
            cleared: cleared,
            board: board,
            progress: progress
        )
    }

    func testTheCardIsDrawnAtItsSize() throws {
        for skin in PlayerSkin.allCases {
            let image = try XCTUnwrap(ResultCard.image(for: result(perfects: 12), skin: skin, scale: 2))
            XCTAssertEqual(image.size, ResultCard.size)
            XCTAssertEqual(image.scale, 2)
        }
    }

    func testTheCardIsUprightAndFullyDrawn() throws {
        let image = try XCTUnwrap(ResultCard.image(for: result(perfects: 12), skin: .arrow, scale: 1)?.cgImage)
        let data = try XCTUnwrap(image.dataProvider?.data as Data?)
        func brightness(atRow row: Int) -> Int {
            let start = row * image.bytesPerRow + 4 * 4
            return data[start..<(start + 3)].reduce(0) { $0 + Int($1) }
        }
        XCTAssertGreaterThan(brightness(atRow: 2), brightness(atRow: image.height / 2))
        XCTAssertGreaterThan(brightness(atRow: image.height / 2), brightness(atRow: image.height - 3))
        XCTAssertGreaterThan(brightness(atRow: 2), 60)
    }

    func testDifferentResultsLookDifferent() throws {
        let best = try XCTUnwrap(ResultCard.image(for: result(perfects: 12), skin: .arrow, scale: 1)?.pngData())
        let same = try XCTUnwrap(ResultCard.image(for: result(perfects: 12), skin: .arrow, scale: 1)?.pngData())
        let other = try XCTUnwrap(ResultCard.image(for: result(perfects: 5, misses: 7), skin: .arrow, scale: 1)?.pngData())
        XCTAssertEqual(best, same)
        XCTAssertNotEqual(best, other)
    }

    func testTheDetailDescribesTheGame() {
        let accuracy = 1.0.formatted(.percent.precision(.fractionLength(1)))
        var clear = result(perfects: 12)
        XCTAssertEqual(clear.cardDetail, "어려움 · 정확도 \(accuracy) · 최대 12콤보")
        clear.isUnranked = true
        XCTAssertTrue(clear.cardDetail.hasSuffix("\n실패 없이 하기"))
        clear.isSection = true
        XCTAssertTrue(clear.cardDetail.hasSuffix("\n구간 연습"))
        XCTAssertTrue(result(perfects: 3, cleared: false, progress: 0.42).cardDetail.hasSuffix("\n곡의 42%까지"))
    }
}

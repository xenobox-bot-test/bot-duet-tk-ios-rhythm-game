import XCTest
@testable import RhythmDodge

@MainActor
final class RankGapTests: XCTestCase {
    func testTheGapLeadsToTheNextRank() throws {
        let gap = try XCTUnwrap(RankGap(rank: .a, bestAccuracy: 0.938))
        XCTAssertEqual(gap.target, .s)
        XCTAssertEqual(gap.accuracy, 0.012, accuracy: 0.0001)
        XCTAssertEqual(gap.text, "S까지 1.2%")
        XCTAssertEqual(RankGap(rank: .b, bestAccuracy: 0.7)?.text, "A까지 15.0%")
        XCTAssertEqual(RankGap(rank: .a, bestAccuracy: 0.97)?.text, "S 바로 앞")
        XCTAssertNil(RankGap(rank: .s, bestAccuracy: 0.96))
        XCTAssertNil(RankGap(rank: nil, bestAccuracy: 0.6))
        XCTAssertNil(RankGap(rank: .c, bestAccuracy: nil))
    }

    func testTheClosestSongComesFirstAndFinishedSongsComeLast() {
        let all = Song.library
        let gaps = [all[1]: 0.2, all[4]: 0.01, all[6]: 0.1]
        let cleared: Set<Song> = [all[0], all[1], all[4], all[6]]
        let songs = SongOrder.closest.sorted(all, isCleared: cleared.contains, gap: { gaps[$0] })
        XCTAssertEqual(Array(songs.prefix(3)), [all[4], all[6], all[1]])
        XCTAssertEqual(songs.last, all[0])
        XCTAssertEqual(songs[3], all[2])
        XCTAssertEqual(Set(songs), Set(all))
    }

    func testTheBestRecentAccuracyIsUsed() {
        var stats = PlayerStats()
        let song = Song.library[3]
        XCTAssertNil(stats.bestAccuracy(of: song, on: .easy))
        for perfects in [6, 9, 7] {
            var board = ScoreBoard()
            for index in 0..<10 {
                board.record(index < perfects ? .perfect : .miss, at: Double(index))
            }
            stats.add(GameResult(song: song, difficulty: .easy, cleared: true, board: board), seconds: 10)
        }
        XCTAssertEqual(stats.bestAccuracy(of: song, on: .easy), 0.9)
        XCTAssertNil(stats.bestAccuracy(of: song, on: .hard))
    }
}

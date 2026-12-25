import XCTest
@testable import RhythmDodge

@MainActor
final class AppFlowTests: XCTestCase {
    func testStartsOnTheSelectionScreen() {
        guard case .select = AppFlow().screen else {
            return XCTFail("expected selection")
        }
    }

    func testStartUsesTheChosenSongAndDifficulty() {
        let flow = AppFlow()
        flow.select(Song.library[2])
        flow.difficulty = .hard
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.chart, Chart(song: Song.library[2], difficulty: .hard))
    }

    func testFinishCarriesTheScoreIntoTheResult() {
        let flow = AppFlow()
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: false)
        guard case .result(let result) = flow.screen else {
            return XCTFail("expected a result")
        }
        XCTAssertEqual(result.board, session.board)
        XCTAssertGreaterThan(result.board.count(of: .miss), 0)
        XCTAssertEqual(result.rank, .failed)
    }

    func testNextSongFollowsTheLibraryAndWrapsAround() {
        let flow = AppFlow()
        flow.difficulty = .hard
        for (index, song) in Song.library.enumerated() {
            flow.select(song)
            flow.start()
            let expected = Song.library[(index + 1) % Song.library.count]
            XCTAssertEqual(flow.nextSong, expected)
            flow.finish(cleared: false)
            flow.startNextSong()
            XCTAssertEqual(flow.song, expected)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            XCTAssertEqual(session.chart.notes, Chart(song: expected, difficulty: .hard).notes)
        }
        flow.showSelection()
    }

    func testTheDailyLeadsBackToTheChosenSong() {
        let flow = AppFlow()
        flow.select(Song.library[3])
        flow.startDaily()
        XCTAssertEqual(flow.nextSong, Song.library[3])
        flow.showSelection()
    }

    func testFinishOutsideAGameIsIgnored() {
        let flow = AppFlow()
        flow.finish(cleared: true)
        guard case .select = flow.screen else {
            return XCTFail("expected selection")
        }
    }

    func testRetryStartsAFreshGame() {
        let flow = AppFlow()
        flow.start()
        flow.finish(cleared: true)
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.board, ScoreBoard())
        flow.finish(cleared: true)
        flow.showSelection()
        guard case .select = flow.screen else {
            return XCTFail("expected selection")
        }
    }
}

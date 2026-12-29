import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class SongMemoTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "memo-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(
            AppFlow(
                store: HighScoreStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                selectionStore: SelectionStore(defaults: defaults)
            )
        )
    }

    private func shownMemo(in flow: AppFlow) throws -> String? {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        let memo = session.intro?.memo
        flow.showSelection()
        return memo
    }

    func testAMemoIsShownWhenItsSongStarts() throws {
        try withFlow { flow in
            let song = Song.library[2]
            flow.select(song)
            flow.start()
            XCTAssertNil(try shownMemo(in: flow))
            flow.save(memo: "  후반에\n왼쪽   조심 ", for: song)
            XCTAssertEqual(flow.memo(for: song), "후반에 왼쪽 조심")
            XCTAssertEqual(flow.memo(for: try XCTUnwrap(song.turbo)), "후반에 왼쪽 조심")
            XCTAssertNil(flow.memo(for: Song.library[0]))
            flow.start()
            XCTAssertEqual(try shownMemo(in: flow), "후반에 왼쪽 조심")
            flow.startDuel()
            XCTAssertNil(try shownMemo(in: flow))
            flow.watchDemo()
            XCTAssertNil(try shownMemo(in: flow))
            flow.save(memo: "   ", for: song)
            XCTAssertNil(flow.memo(for: song))
        }
    }

    func testOnlySongsInTheListKeepMemos() throws {
        func result(_ song: Song) -> GameResult {
            GameResult(song: song, difficulty: .easy, cleared: true, board: ScoreBoard())
        }
        XCTAssertTrue(result(Song.library[0]).canKeepMemo)
        XCTAssertTrue(result(try XCTUnwrap(Song.library[0].turbo)).canKeepMemo)
        XCTAssertFalse(result(try XCTUnwrap(WordSong.song(for: "바다"))).canKeepMemo)
        XCTAssertFalse(result(LaunchOptions.demoSong).canKeepMemo)
    }

    func testLongMemosAreCut() {
        XCTAssertEqual(SongMemo.cleaned(String(repeating: "가", count: 90))?.count, SongMemo.longest)
        XCTAssertNil(SongMemo.cleaned("\n"))
    }
}

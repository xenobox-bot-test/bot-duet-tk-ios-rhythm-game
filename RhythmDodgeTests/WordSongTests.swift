import XCTest
@testable import RhythmDodge

@MainActor
final class WordSongTests: XCTestCase {
    func testTheSameWordAlwaysMakesTheSameSong() throws {
        let song = try XCTUnwrap(WordSong.song(for: "바다"))
        XCTAssertEqual(WordSong.song(for: "  바다 "), song)
        XCTAssertEqual(WordSong.song(for: "바다".decomposedStringWithCanonicalMapping), song)
        XCTAssertEqual(try XCTUnwrap(WordSong.song(for: "Rhythm")).id, try XCTUnwrap(WordSong.song(for: "RHYTHM")).id)
        XCTAssertNotEqual(try XCTUnwrap(WordSong.song(for: "하늘")).id, song.id)
    }

    func testEmptyTextMakesNoSongAndLongTextIsCut() {
        XCTAssertNil(WordSong.song(for: ""))
        XCTAssertNil(WordSong.song(for: " \n "))
        XCTAssertEqual(WordSong.normalized("a  b\nc"), "a b c")
        XCTAssertEqual(WordSong.normalized(String(repeating: "가", count: 40)).count, WordSong.longestWord)
    }

    func testEveryWordCanBeClearedOnEveryDifficulty() throws {
        for word in ["바다", "Rhythm", "고양이", "여름 밤", "1234", "🎵"] {
            let song = try XCTUnwrap(WordSong.song(for: word))
            XCTAssertTrue((96...148).contains(song.beatsPerMinute), word)
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                var engine = GameEngine(chart: chart)
                for move in AutoPlayer(chart: chart).moves {
                    _ = engine.tap(move.lane, at: move.time)
                }
                _ = engine.advance(to: chart.duration)
                XCTAssertEqual(engine.phase, .cleared, "\(word) \(difficulty)")
                XCTAssertEqual(engine.board.count(of: .miss), 0, "\(word) \(difficulty)")
                XCTAssertEqual(engine.board.obstacleHits, 0, "\(word) \(difficulty)")
            }
        }
    }

    func testRecentWordsAreKeptInOrderWithoutRepeats() {
        var recent: [String] = []
        for word in ["a", "b", "c", "A", "d", "e", "f"] {
            recent = WordSong.adding(word, to: recent)
        }
        XCTAssertEqual(recent, ["f", "e", "d", "A", "c"])
    }

    func testSharingInvitesAFriendToTheSameWord() throws {
        let song = try XCTUnwrap(WordSong.song(for: "바다"))
        let shared = GameResult(song: song, difficulty: .normal, cleared: true, board: ScoreBoard()).shareText
        XCTAssertTrue(shared.contains("Rhythm Dodge 바다(보통)"))
        XCTAssertTrue(shared.hasSuffix("같은 곡으로 겨룰 수 있어요!"))
        let usual = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: ScoreBoard())
        XCTAssertFalse(usual.shareText.contains("\n"))
    }

    func testAWordSongCanBeADuel() throws {
        let name = "word-duel-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
        let song = try XCTUnwrap(WordSong.song(for: "바다"))
        flow.startWordDuel(song, autoPlays: true)
        XCTAssertTrue(flow.isDueling)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        XCTAssertEqual(session.chart.duration, Chart(song: song, difficulty: flow.difficulty).duration)
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        guard case .duel(let duel) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        XCTAssertEqual(duel.song, song)
        XCTAssertEqual(duel.player, 2)
        XCTAssertEqual(store.best(for: song, difficulty: flow.difficulty), 0)
        XCTAssertEqual(flow.recentWords, ["바다"])
    }

    func testAWordSongKeepsItsOwnRecordAndNotTheSelection() throws {
        let name = "word-song-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let flow = AppFlow(
            store: store,
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
        let song = try XCTUnwrap(WordSong.song(for: "바다"))
        let selected = flow.song
        flow.startWordSong(song, autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        XCTAssertEqual(session.intro?.title, "바다")
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        XCTAssertGreaterThan(store.best(for: song, difficulty: flow.difficulty), 0)
        XCTAssertEqual(flow.song, selected)
        XCTAssertEqual(SelectionStore(defaults: defaults).recentWords, ["바다"])
        XCTAssertEqual(flow.nextSong, selected)
        XCTAssertEqual(flow.clearProgressText, "클리어 0/\(Song.library.count * Difficulty.allCases.count)")
    }
}

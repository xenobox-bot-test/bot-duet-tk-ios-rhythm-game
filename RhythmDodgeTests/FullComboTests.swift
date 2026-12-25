import XCTest
@testable import RhythmDodge

@MainActor
final class FullComboTests: XCTestCase {
    private func result(cleared: Bool = true, _ change: (inout ScoreBoard) -> Void = { _ in }) -> GameResult {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        board.record(.good, offset: 0.08)
        change(&board)
        return GameResult(song: Song.library[0], difficulty: .normal, cleared: cleared, board: board)
    }

    func testCleanClearIsAFullCombo() {
        XCTAssertTrue(result().isFullCombo)
        XCTAssertTrue(result { $0.recordBlockedObstacle() }.isFullCombo)
        XCTAssertTrue(result { $0.recordHold(completed: true) }.isFullCombo)
    }

    func testAnyBreakPreventsAFullCombo() {
        XCTAssertFalse(result { $0.record(.miss) }.isFullCombo)
        XCTAssertFalse(result { $0.recordObstacleHit() }.isFullCombo)
        XCTAssertFalse(result { $0.recordHold(completed: false) }.isFullCombo)
        XCTAssertFalse(result(cleared: false).isFullCombo)
        XCTAssertFalse(
            GameResult(song: Song.library[0], difficulty: .easy, cleared: true, board: ScoreBoard()).isFullCombo
        )
    }

    func testShareTextMentionsAFullCombo() {
        XCTAssertTrue(result().shareText.hasSuffix("풀콤보"))
        XCTAssertFalse(result { $0.record(.miss) }.shareText.contains("풀콤보"))
    }

    func testFullComboStaysAfterAWorseRun() throws {
        let name = "full-combo-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        let song = Song.library[0]
        _ = store.record(result { $0.record(.miss) })
        XCTAssertFalse(store.hasFullCombo(for: song, difficulty: .normal))
        _ = store.record(result())
        _ = store.record(result { $0.record(.miss) })
        XCTAssertTrue(store.hasFullCombo(for: song, difficulty: .normal))
        XCTAssertFalse(store.hasFullCombo(for: song, difficulty: .hard))
        let flow = AppFlow(store: store)
        flow.difficulty = .normal
        XCTAssertEqual(flow.comboBadge(for: song), .fullCombo)
    }

    func testOnlyPerfectHitsEarnTheHigherBadge() throws {
        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        let perfect = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
        XCTAssertEqual(perfect.comboBadge, .allPerfect)
        XCTAssertTrue(perfect.shareText.hasSuffix("올 퍼펙트"))
        XCTAssertEqual(result().comboBadge, .fullCombo)
        XCTAssertNil(result { $0.record(.miss) }.comboBadge)

        let name = "all-perfect-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        XCTAssertNil(store.comboBadge(for: Song.library[0], difficulty: .normal))
        _ = store.record(perfect)
        _ = store.record(result())
        XCTAssertEqual(store.comboBadge(for: Song.library[0], difficulty: .normal), .allPerfect)
        XCTAssertNil(store.comboBadge(for: Song.library[0], difficulty: .hard))
    }
}

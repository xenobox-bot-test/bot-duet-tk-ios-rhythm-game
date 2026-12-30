import XCTest
@testable import RhythmDodge

@MainActor
final class DuelHistoryTests: XCTestCase {
    private let names = DuelNames(typed: ["민준", "서연"])

    func testWinsAreKeptForEachPairInAnyOrder() {
        var history = DuelHistory()
        history.add(winner: 1, names: names)
        history.add(winner: 1, names: names)
        history.add(winner: 2, names: names)
        let swapped = DuelNames(typed: ["서연", "민준"])
        history.add(winner: 1, names: swapped)
        XCTAssertEqual(history.count(of: 1, names: names), 2)
        XCTAssertEqual(history.count(of: 2, names: names), 2)
        XCTAssertEqual(history.count(of: 2, names: swapped), 2)
        XCTAssertEqual(history.count(of: 1, names: DuelNames(typed: ["민준", "지우"])), 0)
    }

    func testPlayersWithoutTheirOwnNamesHaveNoHistory() {
        var history = DuelHistory()
        history.add(winner: 1, names: DuelNames())
        history.add(winner: 1, names: DuelNames(typed: ["민준", ""]))
        history.add(winner: 1, names: DuelNames(typed: ["민준", " 민준 "]))
        XCTAssertEqual(history, DuelHistory())
    }

    func testTheHistoryIsShownOnceItSaysMoreThanTheSeries() {
        var history = DuelHistory()
        let duel = Duel(song: Song.library[0], difficulty: .normal, names: names)
        XCTAssertNil(history.text(for: duel))
        history.add(winner: 2, names: names)
        XCTAssertEqual(history.text(for: duel), "지금까지 민준 0승 · 서연 1승")
    }

    func testBrokenCountsAreIgnored() {
        XCTAssertEqual(DuelHistory(wins: ["a\nb": [1], "c\nd": [-1, 2]]), DuelHistory())
    }

    func testAFinishedDuelIsKeptForNextTime() throws {
        let name = "duel-history-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SelectionStore(defaults: defaults)
        store.save(names)
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            selectionStore: store
        )
        flow.startDuel(autoPlays: true)
        guard case .playing(let first) = flow.screen else {
            return XCTFail("expected the first turn")
        }
        _ = first.frame(at: 0)
        _ = first.frame(at: first.chart.duration)
        XCTAssertGreaterThan(first.board.score, 0)
        flow.finish(cleared: true)
        XCTAssertEqual(store.duelHistory, DuelHistory())
        flow.continueDuel()
        flow.finish(cleared: false)
        XCTAssertEqual(store.duelHistory.count(of: 1, names: names), 1)
        XCTAssertEqual(store.duelHistory.count(of: 2, names: names), 0)
        XCTAssertEqual(flow.duelHistory, store.duelHistory)
    }
}

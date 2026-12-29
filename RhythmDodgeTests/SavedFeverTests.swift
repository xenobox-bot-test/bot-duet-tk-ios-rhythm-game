import XCTest
@testable import RhythmDodge

@MainActor
final class SavedFeverTests: XCTestCase {
    private let rules = GameRules(savesFever: true)

    private var chart: Chart {
        let notes = (0..<24).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.5) }
        return Chart(notes: notes, approachTime: 1, duration: 20)
    }

    private func play(_ session: GameSession, notes: Range<Int>) {
        for index in notes {
            _ = session.tap(.center, at: 1 + Double(index) * 0.5)
        }
    }

    func testAFullGaugeWaitsForThePlayer() {
        var board = ScoreBoard(rules: rules)
        XCTAssertFalse(board.startFever(at: 0))
        (0..<25).forEach { _ in board.record(.perfect, at: 5) }
        XCTAssertEqual(board.fevers, 0)
        XCTAssertEqual(board.feverProgress, 1)
        XCTAssertTrue(board.isFeverReady)
        XCTAssertTrue(board.startFever(at: 6))
        XCTAssertEqual(board.fevers, 1)
        XCTAssertEqual(board.feverCharge, 0)
        XCTAssertTrue(board.isFever(at: 13.9))
        XCTAssertFalse(board.isFever(at: 14))
        XCTAssertFalse(board.startFever(at: 7))
    }

    func testAMistakeTakesTheReadyFeverAway() {
        var board = ScoreBoard(rules: rules)
        (0..<20).forEach { _ in board.record(.perfect, at: 5) }
        board.record(.miss, at: 6)
        XCTAssertFalse(board.isFeverReady)
        XCTAssertEqual(board.feverCharge, 30)
        XCTAssertFalse(board.startFever(at: 7))
    }

    func testTheSessionStartsItAndTheReplayRepeatsIt() throws {
        let session = GameSession(chart: chart, rules: rules)
        _ = session.frame(at: 0)
        play(session, notes: 0..<10)
        XCTAssertEqual(session.startFever(at: 5.6), [])
        play(session, notes: 10..<21)
        XCTAssertTrue(session.board.isFeverReady)
        XCTAssertTrue(session.startFever(at: 11.2).contains(.feverStarted))
        play(session, notes: 21..<24)
        _ = session.frame(at: 20.5)
        XCTAssertEqual(session.phase, .cleared)
        XCTAssertEqual(session.board.fevers, 1)
        let replay = try XCTUnwrap(session.makeReplay(intro: nil, feedback: nil))
        for step in 0...2050 {
            _ = replay.frame(at: Double(step) / 100)
        }
        XCTAssertEqual(replay.board, session.board)
    }

    func testAnUpwardSwipeStartsIt() {
        let layout = FieldLayout(size: CGSize(width: 300, height: 600))
        XCTAssertFalse(layout.isFeverSwipe(from: 100, to: 150))
        XCTAssertTrue(layout.isFeverSwipe(from: 100, to: 170))
        XCTAssertFalse(layout.isFeverSwipe(from: 200, to: 100))
    }

    func testOnlyMyOwnGamesSaveTheFever() throws {
        let name = "fever-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(store: HighScoreStore(defaults: defaults), settingsStore: SettingsStore(defaults: defaults))
        XCTAssertFalse(flow.settings.savesFever)
        flow.settings.savesFever = true
        XCTAssertTrue(SettingsStore(defaults: defaults).load().savesFever)
        func savesFever() -> Bool? {
            guard case .playing(let session) = flow.screen else {
                return nil
            }
            return session.rules.savesFever
        }
        flow.start()
        XCTAssertEqual(savesFever(), true)
        flow.start(autoPlays: true)
        XCTAssertEqual(savesFever(), false)
        flow.startDaily(on: .now)
        XCTAssertEqual(savesFever(), false)
        flow.startDuel()
        XCTAssertEqual(savesFever(), false)
    }
}

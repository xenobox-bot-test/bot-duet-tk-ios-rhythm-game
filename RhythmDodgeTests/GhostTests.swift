import XCTest
@testable import RhythmDodge

@MainActor
final class GhostTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private func run(_ steps: [(action: PlayedInput.Action, lane: Lane, time: TimeInterval)], isMirrored: Bool = false) -> SavedRun {
        SavedRun(
            score: 100,
            inputs: steps.map {
                PlayedInput(action: $0.action, lane: $0.lane, inputTime: $0.time, engineTime: $0.time)
            },
            inputOffset: 0,
            rules: GameRules(),
            isMirrored: isMirrored,
            speed: .normal,
            noteSeed: nil
        )
    }

    func testTheShadowIsWhereTheBestRunWas() {
        let best = run([(.tap, .left, 1), (.release, .left, 1.5), (.slide, .right, 2), (.fever, .center, 3)])
        let path = GhostPath(run: best, isMirrored: false)
        XCTAssertEqual(path.lane(at: 0), .center)
        XCTAssertEqual(path.lane(at: 1), .left)
        XCTAssertEqual(path.lane(at: 1.9), .left)
        XCTAssertEqual(path.lane(at: 2), .right)
        XCTAssertEqual(path.lane(at: 9), .right)
    }

    func testTheShadowTurnsAroundWithTheLanes() {
        let best = run([(.tap, .left, 1)], isMirrored: true)
        XCTAssertEqual(GhostPath(run: best, isMirrored: true).lane(at: 2), .left)
        XCTAssertEqual(GhostPath(run: best, isMirrored: false).lane(at: 2), .right)
    }

    func testTheSceneMovesTheShadow() {
        let chart = Chart(notes: [], approachTime: 1, duration: 5)
        let path = GhostPath(run: run([(.tap, .right, 1)]), isMirrored: false)
        let scene = GameScene(session: GameSession(chart: chart, ghost: path), size: CGSize(width: 300, height: 600))
        scene.update(100)
        XCTAssertEqual(scene.ghostLane, .center)
        scene.update(101.2)
        XCTAssertEqual(scene.ghostLane, .right)
        let alone = GameScene(session: GameSession(chart: chart), size: CGSize(width: 300, height: 600))
        alone.update(100)
        XCTAssertNil(alone.ghostLane)
    }

    func testTheShadowNeedsTheSettingAndABestRunWithTheSameNotes() throws {
        let name = "ghost-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: folder)
        }
        let store = HighScoreStore(defaults: defaults)
        let runs = SavedRunStore(folder: folder)
        let flow = AppFlow(store: store, settingsStore: SettingsStore(defaults: defaults), runStore: runs)
        let song = flow.song
        XCTAssertNil(try startedGame(in: flow).ghostLane)
        flow.settings.showsGhost = true
        XCTAssertNil(try startedGame(in: flow).ghostLane)

        var board = ScoreBoard()
        board.record(.perfect, offset: 0)
        let result = GameResult(song: song, difficulty: flow.difficulty, cleared: true, board: board)
        XCTAssertTrue(store.record(result))
        runs.save(
            SavedRun(
                score: board.score,
                inputs: run([(.tap, .left, 1)]).inputs,
                inputOffset: 0,
                rules: GameRules(),
                isMirrored: false,
                speed: .normal,
                noteSeed: nil
            ),
            of: song,
            flow.difficulty
        )
        XCTAssertEqual(try startedGame(in: flow).ghostLane, .center)
        flow.settings.shufflesNotes = true
        XCTAssertNil(try startedGame(in: flow).ghostLane)
        flow.settings.shufflesNotes = false
        flow.settings.showsGhost = false
        XCTAssertNil(try startedGame(in: flow).ghostLane)
    }

    private func startedGame(in flow: AppFlow) throws -> GameSession {
        flow.start()
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }
}

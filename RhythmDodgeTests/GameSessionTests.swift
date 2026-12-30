import XCTest
@testable import RhythmDodge

@MainActor
private final class FeedbackSpy: GameFeedback {
    var onInterruption: (() -> Void)?
    private(set) var calls: [String] = []
    private(set) var events: [GameEvent] = []
    private(set) var applied: [GameSettings] = []
    private(set) var beats = 0
    private(set) var warnings = 0
    private(set) var hushes = 0

    func prepare(at time: TimeInterval) { calls.append("prepare \(time)") }
    func start() { calls.append("start") }
    func pause() { calls.append("pause") }
    func resume(at time: TimeInterval) { calls.append("resume \(time)") }
    func stop() { calls.append("stop") }
    func play(_ event: GameEvent) { events.append(event) }
    func beat() { beats += 1 }
    func warn(in lane: Lane) { warnings += 1 }
    func hush() { hushes += 1 }
    func apply(_ settings: GameSettings) { applied.append(settings) }
}

@MainActor
final class GameSessionTests: XCTestCase {
    private let note = Note(id: 0, kind: .beat, lane: .left, time: 2)

    private func makeSession(_ feedback: GameFeedback? = nil) -> GameSession {
        GameSession(chart: Chart(notes: [note], approachTime: 1, duration: 4), feedback: feedback)
    }

    func testPausedTimeDoesNotMoveTheSong() {
        let session = makeSession()
        _ = session.frame(at: 100)
        _ = session.frame(at: 101)
        session.pause()
        XCTAssertEqual(session.frame(at: 150), [])
        XCTAssertEqual(session.tap(.right, at: 150), [])
        XCTAssertEqual(session.time, 1)
        XCTAssertEqual(session.lane, .center)
        session.resume()
        XCTAssertEqual(session.countdown, 3)
        _ = session.frame(at: 152.5)
        XCTAssertEqual(session.countdown, 1)
        _ = session.frame(at: 153)
        XCTAssertNil(session.countdown)
        XCTAssertEqual(session.time, 1)
        _ = session.frame(at: 153.9)
        XCTAssertEqual(session.tap(.left, at: 154), [.judged(note, .perfect)])
    }

    func testTheSongGoesSilentOnceAndStopsCountingBeats() {
        let spy = FeedbackSpy()
        let chart = Chart(notes: [], approachTime: 1, duration: 6, beatDuration: 0.5)
        let session = GameSession(chart: chart, feedback: spy, silentFrom: 2.25)
        _ = session.frame(at: 0)
        for step in 1...20 {
            _ = session.frame(at: Double(step) * 0.1)
        }
        let heard = spy.beats
        XCTAssertGreaterThan(heard, 2)
        XCTAssertFalse(session.isSilent)
        for step in 23...50 {
            _ = session.frame(at: Double(step) * 0.1)
        }
        XCTAssertTrue(session.isSilent)
        XCTAssertEqual(spy.hushes, 1)
        XCTAssertEqual(spy.beats, heard)
    }

    func testAWarningComesOnceBeforeAnObstacleInTheLane() {
        let spy = FeedbackSpy()
        let walls = [
            Note(id: 0, kind: .obstacle, lane: .center, time: 2),
            Note(id: 1, kind: .obstacle, lane: .left, time: 4)
        ]
        let session = GameSession(chart: Chart(notes: walls, approachTime: 1, duration: 6), feedback: spy)
        _ = session.frame(at: 0)
        _ = session.frame(at: 1.2)
        XCTAssertEqual(spy.warnings, 0)
        _ = session.frame(at: 1.4)
        _ = session.frame(at: 1.5)
        XCTAssertEqual(spy.warnings, 1)
        _ = session.tap(.right, at: 1.6)
        _ = session.frame(at: 3.6)
        XCTAssertEqual(spy.warnings, 1)
    }

    func testTheStatusShowsProgressAndScore() {
        let session = makeSession()
        XCTAssertEqual(session.statusText, "곡의 0% · 0점")
        _ = session.frame(at: 0)
        _ = session.tap(.left, at: 2)
        _ = session.frame(at: 3)
        XCTAssertEqual(session.statusText, "곡의 75% · \(1000.formatted())점")
    }

    func testBackgroundGapAfterPauseIsNotCounted() {
        let session = makeSession()
        _ = session.frame(at: 100)
        _ = session.frame(at: 101.5)
        session.pause()
        session.pause()
        _ = session.frame(at: 1000)
        session.resume()
        _ = session.frame(at: 1003)
        XCTAssertEqual(session.time, 1.5)
        XCTAssertEqual(session.board, ScoreBoard())
    }

    func testEveryBeatIsAnnouncedOnceAndNotWhilePaused() {
        let spy = FeedbackSpy()
        let session = makeSession(spy)
        for frame in 0...16 {
            _ = session.frame(at: Double(frame) / 8)
        }
        XCTAssertEqual(spy.beats, 4)
        session.pause()
        _ = session.frame(at: 10)
        _ = session.frame(at: 11)
        XCTAssertEqual(spy.beats, 4)
    }

    func testFeedbackFollowsTheGame() {
        let spy = FeedbackSpy()
        let session = makeSession(spy)
        _ = session.frame(at: 0)
        _ = session.frame(at: 1)
        session.pause()
        session.resume()
        _ = session.frame(at: 4)
        _ = session.tap(.left, at: 5)
        _ = session.frame(at: 8)
        XCTAssertEqual(spy.calls, ["prepare 0.0", "start", "pause", "resume 1.0", "stop"])
        XCTAssertEqual(spy.events, [.judged(note, .perfect), .finished(cleared: true)])
        XCTAssertEqual(session.state.phase, .finished)
    }

    func testLosingTheSoundPausesAndSaysWhy() {
        let spy = FeedbackSpy()
        let session = makeSession(spy)
        spy.onInterruption?()
        XCTAssertFalse(session.isInterrupted)
        _ = session.frame(at: 0)
        _ = session.frame(at: 1)
        spy.onInterruption?()
        XCTAssertEqual(session.state.phase, .paused)
        XCTAssertTrue(session.isInterrupted)
        session.resume()
        XCTAssertFalse(session.isInterrupted)
        _ = session.frame(at: 2)
        spy.onInterruption?()
        XCTAssertNil(session.countdown)
        XCTAssertTrue(session.isInterrupted)
        session.resume()
        _ = session.frame(at: 5)
        XCTAssertEqual(spy.calls, ["prepare 0.0", "start", "pause", "pause", "resume 1.0"])
    }

    func testPausingByHandGivesNoReason() {
        let spy = FeedbackSpy()
        let session = makeSession(spy)
        _ = session.frame(at: 0)
        session.pause()
        spy.onInterruption?()
        XCTAssertFalse(session.isInterrupted)
        XCTAssertEqual(session.state.phase, .paused)
    }

    func testChangingTheSoundReachesTheRunningGame() throws {
        let name = "pause-sound-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SettingsStore(defaults: defaults)
        let spy = FeedbackSpy()
        let flow = AppFlow(settingsStore: store, makeFeedback: { _, _ in spy })
        flow.settings.playsEffects = false
        XCTAssertTrue(spy.applied.isEmpty)
        flow.start()
        flow.settings.playsMusic = false
        XCTAssertEqual(spy.applied.map(\.playsMusic), [false])
        XCTAssertEqual(spy.applied.map(\.playsEffects), [false])
        XCTAssertFalse(store.load().playsMusic)
        flow.showSelection()
        flow.settings.playsMusic = true
        XCTAssertEqual(spy.applied.count, 1)
        flow.startPractice()
        flow.settings.usesHaptics = false
        XCTAssertEqual(spy.applied.count, 2)
        flow.showSelection()
    }

    func testQuittingStopsTheMusic() {
        let spy = FeedbackSpy()
        let flow = AppFlow(makeFeedback: { _, _ in spy })
        flow.start()
        flow.showSelection()
        XCTAssertEqual(spy.calls, ["prepare 0.0", "stop"])
    }

    func testASlowReplayPreparesTheMusicForItsOwnSpeed() throws {
        let session = makeSession()
        _ = session.frame(at: 0)
        _ = session.tap(.left, at: 0.5)
        _ = session.frame(at: 4)
        let spy = FeedbackSpy()
        let replay = try XCTUnwrap(session.makeReplay(from: 1, rate: 0.5, intro: nil, feedback: spy))
        _ = replay.frame(at: 50)
        XCTAssertEqual(replay.time, 1, accuracy: 0.0001)
        _ = replay.frame(at: 51)
        XCTAssertEqual(replay.time, 1.5, accuracy: 0.0001)
        replay.pause()
        replay.resume()
        _ = replay.frame(at: 54)
        XCTAssertEqual(Array(spy.calls.prefix(4)), ["prepare 2.0", "start", "pause", "resume 3.0"])
        XCTAssertEqual(replay.time, 1.5, accuracy: 0.0001)
    }
}

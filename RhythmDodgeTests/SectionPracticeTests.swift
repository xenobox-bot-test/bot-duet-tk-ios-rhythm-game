import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class SectionPracticeTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "section-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults)
            ),
            store
        )
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func outcome(in flow: AppFlow) throws -> GameResult {
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    private func fail(_ flow: AppFlow, at time: TimeInterval) throws -> GameResult {
        flow.start(autoPlays: true)
        let session = try game(in: flow)
        _ = session.frame(at: 0)
        _ = session.frame(at: time)
        flow.finish(cleared: false)
        return try outcome(in: flow)
    }

    func testTheSectionBeginsShortlyBeforeTheFailure() {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let opening = chart.notes[0].time
        XCTAssertNil(chart.sectionStart(before: opening + Chart.sectionLead - 0.1))
        XCTAssertEqual(chart.sectionStart(before: 20), 16)
        let section = chart.section(from: 16)
        XCTAssertEqual(section.notes, chart.notes.filter { $0.time >= 16 })
        XCTAssertEqual(section.duration, chart.duration)
    }

    func testTheSessionStartsInTheMiddleOfTheSong() {
        let note = Note(id: 0, kind: .beat, lane: .left, time: 12)
        let session = GameSession(
            chart: Chart(notes: [note], approachTime: 1, duration: 14),
            intro: GameSession.Intro(title: "곡", detail: "구간"),
            startTime: 10
        )
        XCTAssertEqual(session.frame(at: 100), [])
        XCTAssertEqual(session.time, 10)
        XCTAssertNotNil(session.intro)
        _ = session.frame(at: 101.5)
        XCTAssertNil(session.intro)
        XCTAssertEqual(session.tap(.left, at: 102), [.judged(note, .perfect)])
    }

    func testAFailureOffersASectionThatIsNotRecorded() throws {
        try withFlow { flow, store in
            let failure = try fail(flow, at: 20)
            XCTAssertEqual(try XCTUnwrap(failure.sectionStart), 16, accuracy: 0.001)
            let stats = flow.stats
            let progress = flow.progress
            flow.startSection()
            let session = try game(in: flow)
            XCTAssertTrue(session.neverFails)
            XCTAssertEqual(session.startTime, 16 - session.chart.approachTime, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(session.chart.notes.first).time, 16 - 0.001)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            XCTAssertEqual(session.phase, .cleared)
            flow.finish(cleared: true)
            let practice = try outcome(in: flow)
            XCTAssertTrue(practice.isSection)
            XCTAssertEqual(practice.outcomeText, "연습 끝")
            XCTAssertEqual(practice.recordText, "구간 연습 · 기록 안 됨")
            XCTAssertTrue(practice.shareText.hasSuffix("구간 연습"))
            XCTAssertNil(practice.suggestedDifficulty)
            XCTAssertEqual(store.best(for: practice.song, difficulty: practice.difficulty), 0)
            XCTAssertEqual(flow.stats, stats)
            XCTAssertEqual(flow.progress, progress)
        }
    }

    func testRetryRepeatsTheSectionUntilTheWholeSongIsChosen() throws {
        try withFlow { flow, _ in
            _ = try fail(flow, at: 20)
            flow.startSection()
            flow.restart()
            XCTAssertGreaterThan(try game(in: flow).startTime, 0)
            flow.startWholeSong()
            let session = try game(in: flow)
            XCTAssertEqual(session.startTime, 0)
            XCTAssertFalse(session.neverFails)
            XCTAssertEqual(session.chart, Chart(song: flow.song, difficulty: flow.difficulty))
            flow.showSelection()
        }
    }

    func testAnEarlyFailureHasNoSection() throws {
        try withFlow { flow, _ in
            XCTAssertNil(try fail(flow, at: 3).sectionStart)
            flow.startSection()
            XCTAssertNoThrow(try outcome(in: flow))
        }
    }
}

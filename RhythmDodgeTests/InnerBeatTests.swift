import XCTest
@testable import RhythmDodge

@MainActor
final class InnerBeatTests: XCTestCase {
    private struct UnexpectedScreen: Error {}

    private let beat = 0.5

    private func taps(_ offset: (Int) -> TimeInterval?) -> [TimeInterval] {
        (0..<(InnerBeat.guideBeats + InnerBeat.silentBeats)).compactMap { index in
            offset(index).map { InnerBeat.time(of: index, beat) + $0 }
        }
    }

    func testSteadyTapsHaveNoDifference() throws {
        let score = try XCTUnwrap(InnerBeat(taps: taps { _ in 0 }, beatDuration: beat))
        XCTAssertEqual(score, InnerBeat(average: 0, drift: 0))
        let late = try XCTUnwrap(InnerBeat(taps: taps { _ in 0.08 }, beatDuration: beat))
        XCTAssertEqual(late, score)
    }

    func testRushingAndDraggingAreTold() throws {
        let rushed = try XCTUnwrap(InnerBeat(taps: taps { -0.01 * Double(max($0 - 7, 0)) }, beatDuration: beat))
        XCTAssertEqual(rushed.average, 85)
        XCTAssertEqual(rushed.drift, -145)
        XCTAssertTrue(rushed.driftText.contains("빨라"))
        let dragged = try XCTUnwrap(InnerBeat(taps: taps { 0.01 * Double(max($0 - 7, 0)) }, beatDuration: beat))
        XCTAssertEqual(dragged.average, 85)
        XCTAssertTrue(dragged.driftText.contains("느려"))
        XCTAssertTrue(InnerBeat(average: 10, drift: InnerBeat.steadyDrift).driftText.contains("그대로"))
    }

    func testStoppingWithTheMusicIsNotMeasured() {
        XCTAssertNil(InnerBeat(taps: [], beatDuration: beat))
        XCTAssertNil(InnerBeat(taps: taps { $0 < InnerBeat.guideBeats ? 0 : nil }, beatDuration: beat))
        XCTAssertNil(InnerBeat(taps: taps { $0 < InnerBeat.guideBeats ? nil : 0 }, beatDuration: beat))
        XCTAssertNil(InnerBeat(taps: taps { _ in 0 } + taps { _ in 0.2 }, beatDuration: beat))
        XCTAssertNotNil(InnerBeat(taps: taps { $0 % 6 == 5 ? nil : 0 }, beatDuration: beat))
    }

    func testBetterScoresHaveTheirOwnWords() {
        let texts = [10, 25, 50, 90].map { InnerBeat(average: $0, drift: 0).text }
        XCTAssertEqual(Set(texts).count, 4)
    }

    func testTheNotesEndBeforeTheMusicStops() throws {
        let song = Song.library[0]
        let chart = InnerBeat.chart(for: song)
        let last = try XCTUnwrap(chart.notes.last)
        let silence = InnerBeat.silentStart(for: song)
        XCTAssertEqual(chart.notes.count, InnerBeat.guideBeats)
        XCTAssertGreaterThan(silence, last.time)
        XCTAssertLessThan(silence, last.time + song.beatDuration)
        XCTAssertGreaterThan(chart.duration, silence + Double(InnerBeat.silentBeats - 1) * song.beatDuration)
    }

    func testThePlayedBeatIsMeasuredAndTheBestIsKept() throws {
        let name = "inner-beat-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            settingsStore: SettingsStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults)
        )
        flow.startInnerBeat()
        guard case .innerBeat(let test) = flow.screen else {
            throw UnexpectedScreen()
        }
        play(test, late: 0.03)
        XCTAssertEqual(test.outcome, .measured(InnerBeat(average: 30, drift: 30), isBest: true))
        XCTAssertEqual(flow.stats.bestInnerBeat, 30)
        test.restart()
        XCTAssertEqual(test.outcome, .measuring)
        play(test, late: 0.05)
        XCTAssertEqual(test.outcome, .measured(InnerBeat(average: 50, drift: 50), isBest: false))
        XCTAssertEqual(PlayerStatsStore(defaults: defaults).load().bestInnerBeat, 30)
        test.restart()
        _ = test.session.frame(at: 0)
        _ = test.session.frame(at: test.session.chart.duration)
        test.finish()
        XCTAssertEqual(test.outcome, .tooFewTaps)
        flow.showSelection()
        guard case .select = flow.screen else {
            throw UnexpectedScreen()
        }
    }

    private func play(_ test: InnerBeatTest, late: TimeInterval) {
        let session = test.session
        let duration = session.chart.beatDuration
        _ = session.frame(at: 0)
        for index in 0..<(InnerBeat.guideBeats + InnerBeat.silentBeats) {
            let offset = index < InnerBeat.guideBeats ? 0 : late
            let time = InnerBeat.time(of: index, duration) + offset
            _ = session.frame(at: time)
            _ = session.tap(.center, at: time)
        }
        XCTAssertTrue(session.isSilent)
        _ = session.frame(at: session.chart.duration)
        XCTAssertEqual(session.phase, .cleared)
        test.finish()
    }
}

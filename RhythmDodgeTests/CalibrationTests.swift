import XCTest
@testable import RhythmDodge

@MainActor
final class CalibrationTests: XCTestCase {
    private func timeline(_ offsets: [TimeInterval?]) -> [TimingPoint] {
        offsets.enumerated().map { index, offset in
            TimingPoint(time: Double(index), judgement: offset == nil ? .miss : .good, offset: offset)
        }
    }

    private func play(_ session: GameSession, delay: TimeInterval) {
        _ = session.frame(at: 0)
        for note in session.chart.notes {
            _ = session.tap(.center, at: note.time + delay)
        }
        _ = session.frame(at: session.chart.duration)
    }

    func testTheMedianIgnoresOneBadTap() {
        let taps = timeline([0.04, 0.041, 0.039, 0.04, 0.24, 0.04, 0.042, 0.04, 0.038])
        XCTAssertEqual(Calibration.outcome(for: taps), .measured(milliseconds: 40))
    }

    func testTooFewTapsAreNotMeasured() {
        let taps = timeline([0.04, nil, 0.04, nil, 0.04, nil, 0.04, 0.04, 0.04, 0.04])
        XCTAssertEqual(Calibration.outcome(for: taps), .tooFewTaps)
        XCTAssertEqual(Calibration.outcome(for: []), .tooFewTaps)
    }

    func testTheResultStaysInsideTheSettingsRange() {
        XCTAssertEqual(
            Calibration.outcome(for: timeline(Array(repeating: 0.24, count: 8))),
            .measured(milliseconds: GameSettings.offsetRange.upperBound)
        )
    }

    func testLateAndEarlyTapsAreMeasured() {
        for (delay, expected) in [(0.18, 180), (-0.12, -120), (0.0, 0)] {
            let calibration = Calibration(song: Song.library[0]) {
                GameSession(chart: $0, window: $1, neverFails: true)
            }
            play(calibration.session, delay: delay)
            XCTAssertEqual(calibration.session.phase, .cleared)
            calibration.finish()
            XCTAssertEqual(calibration.outcome, .measured(milliseconds: expected))
        }
    }

    func testRestartMeasuresAgain() {
        let calibration = Calibration(song: Song.library[0]) {
            GameSession(chart: $0, window: $1, neverFails: true)
        }
        let first = calibration.session
        _ = first.frame(at: 0)
        _ = first.frame(at: first.chart.duration)
        XCTAssertEqual(first.phase, .cleared)
        calibration.finish()
        XCTAssertEqual(calibration.outcome, .tooFewTaps)
        calibration.restart()
        XCTAssertEqual(calibration.outcome, .measuring)
        XCTAssertFalse(calibration.session === first)
    }

    func testTheMeasuredOffsetReplacesTheOldOne() throws {
        let name = "calibration-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        flow.settings.setInputOffset(milliseconds: 100)
        flow.startCalibration()
        guard case .calibration(let calibration) = flow.screen else {
            return XCTFail("expected calibration")
        }
        flow.applyCalibration()
        XCTAssertEqual(flow.settings.inputOffsetMilliseconds, 100)
        play(calibration.session, delay: 0.06)
        calibration.finish()
        flow.applyCalibration()
        XCTAssertEqual(flow.settings.inputOffsetMilliseconds, 60)
        guard case .select = flow.screen else {
            return XCTFail("expected the song list")
        }
    }
}

import Foundation
import Observation

@MainActor
@Observable
final class Calibration {
    enum Outcome: Equatable {
        case measuring
        case tooFewTaps
        case measured(milliseconds: Int)
    }

    static let beats = 16
    static let requiredTaps = 8
    static let window = JudgementWindow(perfect: 0.05, good: 0.25)

    private(set) var outcome = Outcome.measuring
    private(set) var session: GameSession

    @ObservationIgnored private let chart: Chart
    @ObservationIgnored private let makeSession: (Chart, JudgementWindow) -> GameSession

    init(song: Song, makeSession: @escaping (Chart, JudgementWindow) -> GameSession) {
        let chart = Self.chart(for: song)
        self.chart = chart
        self.makeSession = makeSession
        session = makeSession(chart, Self.window)
    }

    static func chart(for song: Song) -> Chart {
        let notes = (0..<beats).map { index in
            Note(
                id: index,
                kind: .beat,
                lane: .center,
                time: Double(Chart.leadInBeats + index) * song.beatDuration
            )
        }
        return Chart(
            notes: notes,
            approachTime: 1.6,
            duration: (notes.last?.time ?? 0) + 2 * song.beatDuration,
            beatDuration: song.beatDuration
        )
    }

    static func outcome(for timeline: [TimingPoint]) -> Outcome {
        let offsets = timeline.compactMap(\.offset).sorted()
        guard offsets.count >= requiredTaps else {
            return .tooFewTaps
        }
        let middle = offsets.count / 2
        let median = offsets.count.isMultiple(of: 2) ? (offsets[middle - 1] + offsets[middle]) / 2 : offsets[middle]
        var settings = GameSettings()
        settings.setInputOffset(milliseconds: Int((median * 1000).rounded()))
        return .measured(milliseconds: settings.inputOffsetMilliseconds)
    }

    func finish() {
        guard outcome == .measuring else {
            return
        }
        outcome = Self.outcome(for: session.board.timeline)
    }

    func restart() {
        session.stop()
        session = makeSession(chart, Self.window)
        outcome = .measuring
    }
}

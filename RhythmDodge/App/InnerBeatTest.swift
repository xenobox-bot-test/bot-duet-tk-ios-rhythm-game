import Foundation
import Observation

@MainActor
@Observable
final class InnerBeatTest {
    enum Outcome: Equatable {
        case measuring
        case tooFewTaps
        case measured(InnerBeat, isBest: Bool)
    }

    private(set) var outcome = Outcome.measuring
    private(set) var session: GameSession

    @ObservationIgnored private let makeSession: () -> GameSession
    @ObservationIgnored private let onScore: (InnerBeat) -> Bool

    init(makeSession: @escaping () -> GameSession, onScore: @escaping (InnerBeat) -> Bool) {
        self.makeSession = makeSession
        self.onScore = onScore
        session = makeSession()
    }

    func finish() {
        guard outcome == .measuring else {
            return
        }
        let taps = session.inputs.filter { $0.action == .tap }.map(\.inputTime)
        guard let score = InnerBeat(taps: taps, beatDuration: session.chart.beatDuration) else {
            outcome = .tooFewTaps
            return
        }
        outcome = .measured(score, isBest: onScore(score))
    }

    func restart() {
        session.stop()
        session = makeSession()
        outcome = .measuring
    }
}

import Foundation
import Observation

@MainActor
@Observable
final class GameSession {
    private(set) var board = ScoreBoard()
    private(set) var phase = GameEngine.Phase.playing

    @ObservationIgnored let chart: Chart
    @ObservationIgnored private var engine: GameEngine
    @ObservationIgnored private var clock = GameClock()
    @ObservationIgnored private var autoPlayer: AutoPlayer?

    init(chart: Chart, autoPlays: Bool = false) {
        self.chart = chart
        engine = GameEngine(chart: chart)
        autoPlayer = autoPlays ? AutoPlayer(chart: chart) : nil
    }

    var time: TimeInterval {
        engine.time
    }

    var lane: Lane {
        engine.lane
    }

    func frame(at now: TimeInterval) -> [GameEvent] {
        if !clock.isStarted {
            clock.start(at: now)
        }
        let time = clock.elapsed(at: now)
        var events: [GameEvent] = []
        for move in autoPlayer?.movesDue(at: time) ?? [] {
            events += engine.tap(move.lane, at: move.time)
        }
        events += engine.advance(to: time)
        publish(events)
        return events
    }

    func tap(_ lane: Lane, at now: TimeInterval) -> [GameEvent] {
        guard clock.isStarted, !clock.isPaused, autoPlayer == nil else {
            return []
        }
        let events = engine.tap(lane, at: clock.elapsed(at: now))
        publish(events)
        return events
    }

    private func publish(_ events: [GameEvent]) {
        guard !events.isEmpty else {
            return
        }
        board = engine.board
        phase = engine.phase
    }
}

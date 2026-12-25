import XCTest
@testable import RhythmDodge

final class FrameRateTests: XCTestCase {
    private struct Playthrough: Equatable {
        let events: [GameEvent]
        let board: ScoreBoard
        let phase: GameEngine.Phase
    }

    private func clumsyMoves(for chart: Chart, seed: UInt64) -> [AutoPlayer.Move] {
        var generator = SeededGenerator(seed: seed)
        return AutoPlayer(chart: chart).moves
            .filter { _ in Double.random(in: 0..<1, using: &generator) > 0.08 }
            .map { move in
                AutoPlayer.Move(lane: move.lane, time: move.time + Double.random(in: -0.1...0.1, using: &generator))
            }
            .sorted { $0.time < $1.time }
    }

    private func play(_ chart: Chart, moves: [AutoPlayer.Move], frame: () -> TimeInterval) -> Playthrough {
        var engine = GameEngine(chart: chart)
        var events: [GameEvent] = []
        var remaining = moves[...]
        var now = 0.0
        while now < chart.duration + 1 {
            now += frame()
            while let move = remaining.first, move.time <= now {
                events += engine.tap(move.lane, at: move.time)
                remaining.removeFirst()
            }
            events += engine.advance(to: now)
        }
        return Playthrough(events: events, board: engine.board, phase: engine.phase)
    }

    func testResultDoesNotDependOnTheFrameRate() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                let moves = clumsyMoves(for: chart, seed: song.seed)
                let reference = play(chart, moves: moves) { 1.0 / 120 }
                for rate in [60.0, 30, 7] {
                    let result = play(chart, moves: moves) { 1 / rate }
                    XCTAssertEqual(result, reference, "\(song.id) \(difficulty) \(rate)")
                }
            }
        }
    }

    func testDroppedFramesDoNotChangeTheResult() {
        let chart = Chart(song: Song.library[2], difficulty: .hard)
        let moves = clumsyMoves(for: chart, seed: 5)
        let reference = play(chart, moves: moves) { 1.0 / 120 }
        for seed in UInt64(1)...10 {
            var generator = SeededGenerator(seed: seed)
            let result = play(chart, moves: moves) {
                Double.random(in: 0..<1, using: &generator) < 0.05
                    ? Double.random(in: 0.1...0.6, using: &generator)
                    : 1.0 / 60
            }
            XCTAssertEqual(result, reference, "seed \(seed)")
        }
    }

    func testEveryNoteIsResolvedExactlyOnce() {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .easy)
            let result = play(chart, moves: AutoPlayer(chart: chart).moves) { 1.0 / 24 }
            let resolved = result.events.compactMap { event -> Int? in
                switch event {
                case .judged(let note, _), .obstacleHit(let note), .obstacleDodged(let note): note.id
                case .finished: nil
                }
            }
            XCTAssertEqual(resolved.sorted(), chart.notes.map(\.id).sorted(), song.id)
            XCTAssertEqual(result.phase, .cleared, song.id)
        }
    }
}

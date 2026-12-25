import Foundation

struct AutoPlayer: Sendable {
    struct Move: Equatable, Sendable {
        let lane: Lane
        let time: TimeInterval
    }

    private(set) var moves: [Move]

    init(chart: Chart) {
        let beats = chart.notes.filter { $0.kind.isHittable }
        let obstacles = chart.notes.filter { $0.kind == .obstacle }
        let hits = beats.map { Move(lane: $0.lane, time: $0.time) }
        let dodges = obstacles.map { obstacle in
            let time = obstacle.time - GameEngine.obstacleHalfWidth - 0.03
            let blocked = Set(obstacles.filter { abs($0.time - obstacle.time) < 0.3 }.map(\.lane))
            let next = beats.first { $0.time > obstacle.time && !blocked.contains($0.lane) }
            let free = Lane.allCases.first { !blocked.contains($0) }
            return Move(lane: next?.lane ?? free ?? obstacle.lane, time: time)
        }
        moves = (hits + dodges).sorted { $0.time < $1.time }
    }

    mutating func movesDue(at time: TimeInterval) -> [Move] {
        let due = Array(moves.prefix { $0.time <= time })
        moves.removeFirst(due.count)
        return due
    }
}

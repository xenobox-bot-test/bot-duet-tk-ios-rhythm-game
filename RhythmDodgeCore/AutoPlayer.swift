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
        let dodges = obstacles.compactMap { obstacle -> Move? in
            if obstacle.isLongWall {
                let lane = beats.last { $0.time <= obstacle.time }?.lane ?? .center
                guard lane == obstacle.lane else {
                    return nil
                }
            }
            let time = obstacle.time - GameEngine.obstacleHalfWidth - 0.03
            let blocked = Set(obstacles.filter { Self.blocks($0, dodging: obstacle, at: time) }.map(\.lane))
            let next = beats.first { $0.time > obstacle.time && !blocked.contains($0.lane) }
            let free = Lane.allCases.first { !blocked.contains($0) }
            return Move(lane: next?.lane ?? free ?? obstacle.lane, time: time)
        }
        moves = (hits + dodges).sorted { $0.time < $1.time }
    }

    private static func blocks(_ other: Note, dodging obstacle: Note, at time: TimeInterval) -> Bool {
        guard other.isLongWall else {
            return abs(other.time - obstacle.time) < 0.3
        }
        let halfWidth = GameEngine.obstacleHalfWidth
        return other.time - halfWidth < obstacle.endTime + halfWidth && other.endTime + halfWidth > time
    }

    mutating func movesDue(at time: TimeInterval) -> [Move] {
        let due = Array(moves.prefix { $0.time <= time })
        moves.removeFirst(due.count)
        return due
    }
}

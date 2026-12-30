import Foundation

enum Threat {
    static let warningTime: TimeInterval = 0.6

    static func level(of notes: some Sequence<Note>, in lane: Lane, at time: TimeInterval) -> Double {
        notes.reduce(0) { level, note in
            guard note.kind == .obstacle, note.lane == lane else {
                return level
            }
            let start = note.time - GameEngine.obstacleHalfWidth
            let remaining = max(start - time, 0)
            guard remaining < warningTime, time < note.endTime + GameEngine.obstacleHalfWidth else {
                return level
            }
            return max(level, 1 - remaining / warningTime)
        }
    }
}

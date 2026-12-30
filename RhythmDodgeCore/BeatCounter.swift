import Foundation

struct BeatCounter: Equatable, Sendable {
    let beatDuration: TimeInterval
    private var beat: Int

    init(beatDuration: TimeInterval, startTime: TimeInterval = 0) {
        self.beatDuration = beatDuration
        beat = Self.beat(at: startTime, beatDuration: beatDuration)
    }

    mutating func reachesNewBeat(at time: TimeInterval) -> Bool {
        let current = Self.beat(at: time, beatDuration: beatDuration)
        guard current > beat else {
            return false
        }
        beat = current
        return true
    }

    private static func beat(at time: TimeInterval, beatDuration: TimeInterval) -> Int {
        guard beatDuration > 0 else {
            return 0
        }
        return Int((time / beatDuration + 0.000_001).rounded(.down))
    }
}

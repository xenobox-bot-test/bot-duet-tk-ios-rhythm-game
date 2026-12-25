import Foundation

struct BeatPulse: Equatable, Sendable {
    let beatDuration: TimeInterval

    func strength(at time: TimeInterval) -> Double {
        guard beatDuration > 0, time >= 0 else {
            return 0
        }
        let phase = time.truncatingRemainder(dividingBy: beatDuration) / beatDuration
        return pow(1 - phase, 3)
    }
}

import Foundation

struct CountIn: Equatable, Sendable {
    static let beats = 3

    let firstHit: TimeInterval?
    let beatDuration: TimeInterval

    init(chart: Chart, startTime: TimeInterval = 0) {
        firstHit = chart.notes.lazy
            .filter { $0.kind.isHittable && $0.time >= startTime }
            .map(\.time)
            .min()
        beatDuration = chart.beatDuration
    }

    func number(at time: TimeInterval) -> Int? {
        guard let firstHit, beatDuration > 0, time < firstHit else {
            return nil
        }
        let left = Int(((firstHit - time) / beatDuration - 0.000_001).rounded(.up))
        return (1...Self.beats).contains(left) ? left : nil
    }
}

import Foundation

struct TimingRing: Equatable, Sendable {
    static let lead: TimeInterval = 0.7
    static let grace: TimeInterval = 0.05

    let lane: Lane
    let remaining: TimeInterval

    init?(notes: [Note], at time: TimeInterval) {
        let next = notes
            .filter { $0.kind.isHittable && $0.time >= time - Self.grace }
            .min { $0.time < $1.time }
        guard let next, next.time - time <= Self.lead else {
            return nil
        }
        lane = next.lane
        remaining = max(next.time - time, 0)
    }

    var scale: Double {
        1 + 1.6 * remaining / Self.lead
    }

    var opacity: Double {
        1 - 0.75 * remaining / Self.lead
    }
}

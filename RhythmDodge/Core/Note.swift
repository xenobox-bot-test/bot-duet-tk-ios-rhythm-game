import Foundation

struct Note: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case beat
        case obstacle
        case shield

        var isHittable: Bool {
            self != .obstacle
        }
    }

    let id: Int
    let kind: Kind
    let lane: Lane
    let time: TimeInterval
    var hold: TimeInterval = 0

    var isHold: Bool {
        hold > 0
    }

    var endTime: TimeInterval {
        time + hold
    }
}

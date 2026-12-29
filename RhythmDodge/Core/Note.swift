import Foundation

struct Note: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case beat
        case obstacle
        case shield
        case heart
        case bolt

        var isHittable: Bool {
            self != .obstacle
        }
    }

    static let slideRange = 0.15...0.5

    let id: Int
    let kind: Kind
    let lane: Lane
    let time: TimeInterval
    var hold: TimeInterval = 0
    var origin: Lane?

    var isHold: Bool {
        hold > 0 && kind.isHittable
    }

    var isLongWall: Bool {
        hold > 0 && !kind.isHittable
    }

    var endTime: TimeInterval {
        time + hold
    }

    func lanePosition(at progress: Double) -> Double {
        let end = Double(lane.rawValue)
        guard let origin else {
            return end
        }
        let range = Self.slideRange
        let part = min(max((progress - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1)
        let eased = part * part * (3 - 2 * part)
        return Double(origin.rawValue) + (end - Double(origin.rawValue)) * eased
    }
}

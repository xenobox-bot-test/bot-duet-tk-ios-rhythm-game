import Foundation

struct Note: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case beat
        case obstacle
    }

    let id: Int
    let kind: Kind
    let lane: Lane
    let time: TimeInterval
}

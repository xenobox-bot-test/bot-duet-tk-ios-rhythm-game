import CoreGraphics

enum Backdrop: String, CaseIterable, Codable, Identifiable, Sendable {
    case automatic
    case stars
    case rain
    case snow
    case plain

    var id: Self { self }

    var title: String {
        switch self {
        case .automatic: "곡에 맞게"
        case .stars: "별"
        case .rain: "비"
        case .snow: "눈"
        case .plain: "없음"
        }
    }

    var count: Int {
        switch self {
        case .automatic, .stars: 28
        case .rain: 36
        case .snow: 40
        case .plain: 0
        }
    }

    var speed: Double {
        switch self {
        case .rain: 6
        case .snow: 2
        case .automatic, .stars, .plain: 1
        }
    }

    var sway: Double {
        self == .snow ? 0.03 : 0
    }

    func resolved(for song: Song?) -> Backdrop {
        self == .automatic ? song?.backdrop ?? .stars : self
    }

    func size(depth: Double) -> CGSize {
        switch self {
        case .automatic, .stars, .plain: CGSize(width: 2 + 3 * depth, height: 2 + 3 * depth)
        case .rain: CGSize(width: 1.5, height: 8 + 16 * depth)
        case .snow: CGSize(width: 3 + 4 * depth, height: 3 + 4 * depth)
        }
    }
}

extension Song {
    var backdrop: Backdrop {
        switch original?.id ?? id {
        case "summer-rain", "thunder": .rain
        case "carousel", "last-train": .snow
        default: .stars
        }
    }
}

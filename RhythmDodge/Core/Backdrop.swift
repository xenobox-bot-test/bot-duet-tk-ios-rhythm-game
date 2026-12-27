import CoreGraphics

enum Backdrop: String, CaseIterable, Codable, Identifiable, Sendable {
    case stars
    case rain
    case plain

    var id: Self { self }

    var title: String {
        switch self {
        case .stars: "별"
        case .rain: "비"
        case .plain: "없음"
        }
    }

    var count: Int {
        switch self {
        case .stars: 28
        case .rain: 36
        case .plain: 0
        }
    }

    var speed: Double {
        self == .rain ? 6 : 1
    }

    func size(depth: Double) -> CGSize {
        switch self {
        case .stars, .plain: CGSize(width: 2 + 3 * depth, height: 2 + 3 * depth)
        case .rain: CGSize(width: 1.5, height: 8 + 16 * depth)
        }
    }
}

import CoreGraphics

enum MoveTrail: String, CaseIterable, Codable, Identifiable, Sendable {
    case shadow
    case star
    case heart
    case petal
    case rainbow
    case off

    var id: Self { self }

    var title: String {
        switch self {
        case .shadow: "잔상"
        case .star: "별"
        case .heart: "하트"
        case .petal: "꽃잎"
        case .rainbow: "무지개"
        case .off: "없음"
        }
    }

    var pieceCount: Int {
        switch self {
        case .shadow: 3
        case .star, .heart: 5
        case .petal: 6
        case .rainbow: 7
        case .off: 0
        }
    }

    var piecePath: CGPath? {
        switch self {
        case .shadow, .rainbow, .off: nil
        case .star: HitEffect.starPath(radius: 11)
        case .heart: HitEffect.heart.piecePath
        case .petal: HitEffect.petal.piecePath
        }
    }

    func rotation(at index: Int) -> CGFloat {
        self == .petal ? CGFloat(index) * .pi / 3 : 0
    }

    var duration: Double {
        self == .shadow ? 0.22 : 0.4
    }

    func hue(at index: Int) -> Double? {
        self == .rainbow ? Double(index) / Double(pieceCount) : nil
    }
}

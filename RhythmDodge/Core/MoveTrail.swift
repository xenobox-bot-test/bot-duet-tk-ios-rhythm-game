enum MoveTrail: String, CaseIterable, Codable, Identifiable, Sendable {
    case shadow
    case star
    case rainbow
    case off

    var id: Self { self }

    var title: String {
        switch self {
        case .shadow: "잔상"
        case .star: "별"
        case .rainbow: "무지개"
        case .off: "없음"
        }
    }

    var pieceCount: Int {
        switch self {
        case .shadow: 3
        case .star: 5
        case .rainbow: 7
        case .off: 0
        }
    }

    var duration: Double {
        self == .shadow ? 0.22 : 0.4
    }

    func hue(at index: Int) -> Double? {
        self == .rainbow ? Double(index) / Double(pieceCount) : nil
    }
}

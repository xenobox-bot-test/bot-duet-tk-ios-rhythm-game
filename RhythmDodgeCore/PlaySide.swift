enum PlaySide: String, CaseIterable, Codable, Identifiable, Sendable {
    case full
    case left
    case right

    var id: Self { self }

    var title: String {
        switch self {
        case .full: "화면 전체"
        case .left: "왼손"
        case .right: "오른손"
        }
    }

    var widthRatio: Double {
        self == .full ? 1 : 0.7
    }
}

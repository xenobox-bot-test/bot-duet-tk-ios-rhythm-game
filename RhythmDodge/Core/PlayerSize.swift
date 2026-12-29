enum PlayerSize: String, CaseIterable, Codable, Identifiable, Sendable {
    case small
    case normal
    case large

    var id: Self { self }

    var title: String {
        switch self {
        case .small: "작게"
        case .normal: "보통"
        case .large: "크게"
        }
    }

    var scale: Double {
        switch self {
        case .small: 0.75
        case .normal: 1
        case .large: 1.3
        }
    }
}

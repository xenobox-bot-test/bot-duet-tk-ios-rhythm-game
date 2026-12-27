enum HitLineHeight: String, CaseIterable, Codable, Identifiable, Sendable {
    case normal
    case high
    case highest

    var id: Self { self }

    var title: String {
        switch self {
        case .normal: "보통"
        case .high: "높게"
        case .highest: "아주 높게"
        }
    }

    var ratio: Double {
        switch self {
        case .normal: 0.18
        case .high: 0.24
        case .highest: 0.3
        }
    }
}

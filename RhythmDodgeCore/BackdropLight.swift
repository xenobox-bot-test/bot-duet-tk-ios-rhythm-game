enum BackdropLight: String, CaseIterable, Codable, Identifiable, Sendable {
    case normal
    case soft
    case dark

    var id: Self { self }

    var title: String {
        switch self {
        case .normal: "보통"
        case .soft: "어둡게"
        case .dark: "아주 어둡게"
        }
    }

    var level: Double {
        switch self {
        case .normal: 1
        case .soft: 0.55
        case .dark: 0.2
        }
    }
}

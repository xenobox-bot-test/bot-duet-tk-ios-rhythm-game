enum NoteSize: String, CaseIterable, Codable, Identifiable, Sendable {
    case normal
    case large

    var id: Self { self }

    var title: String {
        switch self {
        case .normal: "보통"
        case .large: "크게"
        }
    }

    var scale: Double {
        switch self {
        case .normal: 1
        case .large: 1.35
        }
    }
}

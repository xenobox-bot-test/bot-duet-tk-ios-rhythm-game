enum JudgementText: String, CaseIterable, Codable, Identifiable, Sendable {
    case all
    case notPerfect
    case off

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "모두"
        case .notPerfect: "Good·Miss만"
        case .off: "없음"
        }
    }

    func shows(_ judgement: Judgement) -> Bool {
        switch self {
        case .all: true
        case .notPerfect: judgement != .perfect
        case .off: false
        }
    }
}

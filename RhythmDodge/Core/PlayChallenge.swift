enum PlayChallenge: CaseIterable, Sendable {
    case hidden
    case shuffled
    case oneMistake

    var title: String {
        switch self {
        case .hidden: "노트 숨기기"
        case .shuffled: "노트 섞기"
        case .oneMistake: "한 번 틀리면 끝"
        }
    }

    static func text(for challenges: [PlayChallenge]) -> String? {
        challenges.isEmpty ? nil : challenges.map(\.title).joined(separator: " · ")
    }
}

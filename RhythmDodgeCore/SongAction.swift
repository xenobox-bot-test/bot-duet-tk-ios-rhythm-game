enum SongAction: String, CaseIterable, Identifiable, Sendable {
    case start
    case turbo
    case race
    case demo
    case best
    case hardPart
    case pin
    case unpin

    var id: Self { self }

    var title: String {
        switch self {
        case .start: "바로 시작"
        case .turbo: "터보로 시작"
        case .race: "컴퓨터와 겨루기"
        case .demo: "시범 보기"
        case .best: "최고 기록 다시 보기"
        case .hardPart: "자주 틀리는 부분 연습"
        case .pin: "위로 고정"
        case .unpin: "고정 풀기"
        }
    }

    var icon: String {
        switch self {
        case .start: "play.fill"
        case .turbo: "hare.fill"
        case .race: "cpu"
        case .demo: "play.rectangle"
        case .best: "trophy"
        case .hardPart: "scope"
        case .pin: "pin"
        case .unpin: "pin.slash"
        }
    }

    static func choices(
        isCleared: Bool,
        isPinned: Bool,
        hasBestRun: Bool = false,
        hasHardPart: Bool = false
    ) -> [SongAction] {
        allCases.filter { action in
            switch action {
            case .start, .race, .demo: true
            case .turbo: isCleared
            case .best: hasBestRun
            case .hardPart: hasHardPart
            case .pin: !isPinned
            case .unpin: isPinned
            }
        }
    }
}

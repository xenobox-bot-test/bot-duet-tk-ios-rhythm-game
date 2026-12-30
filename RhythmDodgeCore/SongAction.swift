enum SongAction: String, CaseIterable, Identifiable, Sendable {
    case start
    case turbo
    case demo
    case pin
    case unpin

    var id: Self { self }

    var title: String {
        switch self {
        case .start: "바로 시작"
        case .turbo: "터보로 시작"
        case .demo: "시범 보기"
        case .pin: "위로 고정"
        case .unpin: "고정 풀기"
        }
    }

    var icon: String {
        switch self {
        case .start: "play.fill"
        case .turbo: "hare.fill"
        case .demo: "play.rectangle"
        case .pin: "pin"
        case .unpin: "pin.slash"
        }
    }

    static func choices(isCleared: Bool, isPinned: Bool) -> [SongAction] {
        [.start] + (isCleared ? [.turbo] : []) + [.demo, isPinned ? .unpin : .pin]
    }
}

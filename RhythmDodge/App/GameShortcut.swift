import Observation

enum GameShortcut: Equatable, Sendable {
    case daily
    case endless
    case lastSong
    case timeCourse(minutes: Int)
    case weeklyCourse
    case pick

    init(link: WidgetLink) {
        self = switch link {
        case .daily: .daily
        case .weekly: .weeklyCourse
        case .pick: .pick
        }
    }
}

@MainActor
@Observable
final class ShortcutInbox {
    static let shared = ShortcutInbox()

    private(set) var pending: GameShortcut?

    func ask(for shortcut: GameShortcut) {
        pending = shortcut
    }

    func take() -> GameShortcut? {
        defer { pending = nil }
        return pending
    }
}

import AppIntents

struct StartDailyIntent: AppIntent {
    static let title: LocalizedStringResource = "오늘의 도전 시작"
    static let description = IntentDescription("앱을 열고 오늘의 도전을 바로 시작해요.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.ask(for: .daily)
        return .result()
    }
}

struct StartEndlessIntent: AppIntent {
    static let title: LocalizedStringResource = "끝없는 도전 시작"
    static let description = IntentDescription("앱을 열고 끝없는 도전을 바로 시작해요.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.ask(for: .endless)
        return .result()
    }
}

struct StartLastSongIntent: AppIntent {
    static let title: LocalizedStringResource = "마지막에 고른 곡 시작"
    static let description = IntentDescription("앱을 열고 마지막에 고른 곡을 바로 시작해요.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.ask(for: .lastSong)
        return .result()
    }
}

struct GameShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartDailyIntent(),
            phrases: ["\(.applicationName) 오늘의 도전 시작", "\(.applicationName) 오늘의 도전"],
            shortTitle: "오늘의 도전",
            systemImageName: "calendar"
        )
        AppShortcut(
            intent: StartEndlessIntent(),
            phrases: ["\(.applicationName) 끝없는 도전 시작", "\(.applicationName) 끝없는 도전"],
            shortTitle: "끝없는 도전",
            systemImageName: "infinity"
        )
        AppShortcut(
            intent: StartLastSongIntent(),
            phrases: ["\(.applicationName) 바로 시작", "\(.applicationName) 마지막 곡 시작"],
            shortTitle: "마지막 곡",
            systemImageName: "play.fill"
        )
    }
}

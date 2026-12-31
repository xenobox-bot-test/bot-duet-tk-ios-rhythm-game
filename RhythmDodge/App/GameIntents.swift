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

struct StartPickIntent: AppIntent {
    static let title: LocalizedStringResource = "오늘의 추천 곡 시작"
    static let description = IntentDescription("앱을 열고 오늘의 추천 곡을 바로 시작해요.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.ask(for: .pick)
        return .result()
    }
}

enum CourseTime: Int, AppEnum {
    case three = 3
    case five = 5
    case ten = 10

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "코스 시간"
    static let caseDisplayRepresentations: [CourseTime: DisplayRepresentation] = [
        .three: "3분",
        .five: "5분",
        .ten: "10분"
    ]
}

struct StartTimeCourseIntent: AppIntent {
    static let title: LocalizedStringResource = "시간에 맞춰 시작"
    static let description = IntentDescription("앱을 열고 고른 시간에 맞는 곡들을 이어서 시작해요.")
    static let openAppWhenRun = true

    @Parameter(title: "시간", default: .five)
    var time: CourseTime

    @MainActor
    func perform() async throws -> some IntentResult {
        ShortcutInbox.shared.ask(for: .timeCourse(minutes: time.rawValue))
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
        AppShortcut(
            intent: StartPickIntent(),
            phrases: ["\(.applicationName) 추천 곡 시작", "\(.applicationName) 오늘의 추천 곡"],
            shortTitle: "추천 곡",
            systemImageName: "star.fill"
        )
        AppShortcut(
            intent: StartTimeCourseIntent(),
            phrases: ["\(.applicationName) \(\.$time) 코스 시작", "\(.applicationName) 시간에 맞춰 시작"],
            shortTitle: "시간 코스",
            systemImageName: "timer"
        )
    }
}

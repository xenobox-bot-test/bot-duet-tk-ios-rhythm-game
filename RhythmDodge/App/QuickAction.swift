import UIKit
import UserNotifications

enum QuickAction: String, CaseIterable {
    case daily
    case lastSong
    case fiveMinutes
    case endless

    var title: String {
        switch self {
        case .daily: "오늘의 도전"
        case .lastSong: "마지막에 고른 곡"
        case .fiveMinutes: "5분만 하기"
        case .endless: "끝없는 도전"
        }
    }

    var icon: String {
        switch self {
        case .daily: "calendar"
        case .lastSong: "play.fill"
        case .fiveMinutes: "timer"
        case .endless: "infinity"
        }
    }

    var shortcut: GameShortcut {
        switch self {
        case .daily: .daily
        case .lastSong: .lastSong
        case .fiveMinutes: .timeCourse(minutes: 5)
        case .endless: .endless
        }
    }

    @MainActor
    var item: UIApplicationShortcutItem {
        UIApplicationShortcutItem(
            type: rawValue,
            localizedTitle: title,
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(systemImageName: icon)
        )
    }

    @MainActor
    static func ask(for type: String, in inbox: ShortcutInbox = .shared) -> Bool {
        guard let action = QuickAction(rawValue: type) else {
            return false
        }
        inbox.ask(for: action.shortcut)
        return true
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    private let reminderTaps = ReminderTaps()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = reminderTaps
        application.shortcutItems = QuickAction.allCases.map { $0.item }
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let item = options.shortcutItem {
            _ = QuickAction.ask(for: item.type)
        }
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(QuickAction.ask(for: shortcutItem.type))
    }
}

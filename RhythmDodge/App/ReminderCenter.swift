import Foundation
import UserNotifications

@MainActor
protocol ReminderCenter: AnyObject {
    func requestPermission() async -> Bool
    func replace(with dates: [Date])
}

@MainActor
final class LiveReminderCenter: ReminderCenter {
    private static let identifiers = (0..<DailyReminder.days).map { "\(DailyReminder.identifierPrefix)\($0)" }

    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func replace(with dates: [Date]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.identifiers)
        for (identifier, date) in zip(Self.identifiers, dates) {
            let content = UNMutableNotificationContent()
            content.title = "오늘의 도전이 기다려요"
            content.body = DailyReminder.text(for: date)
            content.sound = .default
            let parts = DailyChallenge.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }
    }
}

final class ReminderTaps: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let identifier = response.notification.request.identifier
        let isOpened = response.actionIdentifier == UNNotificationDefaultActionIdentifier
        Task { @MainActor in
            if isOpened {
                Self.open(identifier, in: .shared)
            }
        }
        completionHandler()
    }

    @MainActor
    static func open(_ identifier: String, in inbox: ShortcutInbox) {
        if identifier.hasPrefix(DailyReminder.identifierPrefix) {
            inbox.ask(for: .daily)
        }
    }
}

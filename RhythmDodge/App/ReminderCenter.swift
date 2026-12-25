import Foundation
import UserNotifications

@MainActor
protocol ReminderCenter: AnyObject {
    func requestPermission() async -> Bool
    func replace(with dates: [Date])
}

@MainActor
final class LiveReminderCenter: ReminderCenter {
    private static let identifiers = (0..<DailyReminder.days).map { "daily-reminder-\($0)" }

    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func replace(with dates: [Date]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.identifiers)
        for (identifier, date) in zip(Self.identifiers, dates) {
            let content = UNMutableNotificationContent()
            content.title = "오늘의 도전이 기다려요"
            content.body = "한 곡만 깨면 연속 기록이 이어져요."
            content.sound = .default
            let parts = DailyChallenge.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }
    }
}

import Foundation

enum DailyReminder {
    static let days = 7
    static let hours = 6...23
    static let identifierPrefix = "daily-reminder-"

    static func text(for date: Date, calendar: Calendar = DailyChallenge.calendar) -> String {
        let challenge = DailyChallenge(date: date, calendar: calendar)
        guard let title = challenge.rule.title, let detail = challenge.rule.detail else {
            return "한 곡만 깨면 연속 기록이 이어져요."
        }
        return "오늘의 규칙은 \"\(title)\", 난이도는 \(challenge.difficulty.title)이에요. \(detail)."
    }

    static func dates(
        after now: Date,
        hour: Int,
        skipsToday: Bool,
        calendar: Calendar = DailyChallenge.calendar
    ) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let dates: [Date] = (0...days).compactMap { offset in
            guard offset > 0 || !skipsToday,
                  let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  date > now else {
                return nil
            }
            return date
        }
        return Array(dates.prefix(days))
    }
}

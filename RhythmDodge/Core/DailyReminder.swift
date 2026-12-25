import Foundation

enum DailyReminder {
    static let days = 7
    static let hours = 6...23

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

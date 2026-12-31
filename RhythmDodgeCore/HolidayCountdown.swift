import Foundation

struct HolidayCountdown: Equatable, Sendable {
    static let shownDays = 3
    static let eveningHour = 18

    let text: String
    let icon: String

    init?(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let today = calendar.startOfDay(for: date)
        switch Holiday(date: date, calendar: calendar) {
        case .newYearsEve:
            guard calendar.component(.hour, from: date) >= Self.eveningHour,
                  let midnight = calendar.date(byAdding: .day, value: 1, to: today) else {
                return nil
            }
            let minutes = Int((midnight.timeIntervalSince(date) / 60).rounded(.up))
            text = "\(Holiday.newYear.name)까지 \(Self.timeText(minutes: minutes)) 남았어요"
            icon = "hourglass"
        case .some:
            return nil
        case nil:
            let coming = (1...Self.shownDays).compactMap { days in
                calendar.date(byAdding: .day, value: days, to: today).flatMap { day in
                    Holiday.starting(on: day, calendar: calendar).map { (holiday: $0, days: days) }
                }
            }.first
            guard let coming else {
                return nil
            }
            text = coming.days == 1
                ? "내일은 \(coming.holiday.name)이에요!"
                : "\(coming.holiday.name)까지 \(coming.days)일 남았어요"
            icon = coming.holiday.icon
        }
    }

    static func timeText(minutes: Int) -> String {
        let parts = [(minutes / 60, "시간"), (minutes % 60, "분")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0)\($0.1)" }.joined(separator: " ")
    }
}

extension Holiday {
    static func starting(on date: Date, calendar: Calendar) -> Holiday? {
        let day = PlayCalendar.number(of: date, calendar: calendar) % 10_000
        return allCases.first { $0 != .newYearsEve && $0.countedDay == day }
    }

    private var countedDay: Int {
        self == .christmas ? days.upperBound : days.lowerBound
    }
}

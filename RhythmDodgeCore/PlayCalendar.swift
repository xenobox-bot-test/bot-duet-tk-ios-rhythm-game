import Foundation

struct PlayCalendar: Equatable, Sendable {
    struct Day: Equatable, Sendable {
        let number: Int
        let plays: Int

        var dayOfMonth: Int {
            number % 100
        }

        var level: Int {
            switch plays {
            case ..<1: 0
            case ..<3: 1
            case ..<6: 2
            default: 3
            }
        }
    }

    static let weekCount = 5
    static let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

    let weeks: [[Day?]]

    init(plays: [Int: Int], endingOn date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let today = calendar.startOfDay(for: date)
        let column = calendar.component(.weekday, from: today) - 1
        let last = (Self.weekCount - 1) * 7 + column
        weeks = (0..<Self.weekCount).map { week in
            (0..<7).map { weekday in
                let offset = week * 7 + weekday - last
                guard offset <= 0, let day = calendar.date(byAdding: .day, value: offset, to: today) else {
                    return nil
                }
                let number = Self.number(of: day, calendar: calendar)
                return Day(number: number, plays: plays[number] ?? 0)
            }
        }
    }

    var activeDays: Int {
        weeks.joined().compactMap { $0 }.filter { $0.plays > 0 }.count
    }

    var activeDaysThisWeek: Int {
        thisWeek.filter { $0.plays > 0 }.count
    }

    var openDaysThisWeek: Int {
        7 - thisWeek.count + (thisWeek.last?.plays == 0 ? 1 : 0)
    }

    var hasPlayedToday: Bool {
        (thisWeek.last?.plays ?? 0) > 0
    }

    var streak: Int {
        let days = daysBeforeToday
        let lastBreak = days.lastIndex { $0.plays == 0 } ?? -1
        return days.count - 1 - lastBreak + (hasPlayedToday ? 1 : 0)
    }

    var streakText: String? {
        let streak = self.streak
        guard streak >= 2 else {
            return nil
        }
        let isOpen = daysBeforeToday.allSatisfy { $0.plays > 0 }
        if hasPlayedToday {
            return isOpen ? "\(streak)일 이상 이어서 플레이 중이에요" : "\(streak)일째 이어서 플레이 중이에요"
        }
        return isOpen ? "오늘도 한 판 하면 계속 이어져요" : "오늘 한 판 하면 \(streak + 1)일째 이어져요"
    }

    private var daysBeforeToday: [Day] {
        Array(weeks.joined().compactMap { $0 }.dropLast())
    }

    private var thisWeek: [Day] {
        weeks[Self.weekCount - 1].compactMap { $0 }
    }

    var summary: String {
        "최근 \(Self.weekCount)주 가운데 \(activeDays)일 플레이"
    }

    var weekText: String {
        let week = thisWeek.map(\.plays)
        let before = weeks[Self.weekCount - 2].prefix(week.count).compactMap { $0?.plays }
        let plays = week.reduce(0, +)
        let change = plays - before.reduce(0, +)
        let comparison = switch change {
        case 1...: "지난주 이맘때보다 \(change)판 많아요"
        case 0: "지난주 이맘때와 같아요"
        default: "지난주 이맘때는 \(plays - change)판이었어요"
        }
        return "이번 주 \(plays)판 · \(comparison)"
    }

    static func number(of date: Date, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    static func adding(_ date: Date, to plays: [Int: Int], calendar: Calendar = DailyChallenge.calendar) -> [Int: Int] {
        let oldest = calendar.date(byAdding: .day, value: -weekCount * 7, to: date) ?? date
        let limit = number(of: oldest, calendar: calendar)
        var kept = plays.filter { $0.key > limit }
        kept[number(of: date, calendar: calendar), default: 0] += 1
        return kept
    }
}

import Foundation

struct MonthlyPlays: Equatable, Sendable {
    struct Month: Identifiable, Equatable, Sendable {
        let number: Int
        let plays: Int

        var id: Int { number }

        var title: String {
            "\(number % 100)월"
        }
    }

    static let shownCount = 6
    static let keptCount = 13

    let months: [Month]

    init?(plays: [Int: Int], endingOn date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let today = Self.number(of: date, calendar: calendar)
        months = (0..<Self.shownCount).reversed().map { offset in
            let number = Self.month(offset, before: today)
            return Month(number: number, plays: plays[number] ?? 0)
        }
        guard months.filter({ $0.plays > 0 }).count > 1 else {
            return nil
        }
    }

    var text: String {
        let current = months[Self.shownCount - 1].plays
        let previous = months[Self.shownCount - 2].plays
        return "이번 달 \(current.formatted())판 · 지난달 \(previous.formatted())판"
    }

    static func number(of date: Date, calendar: Calendar) -> Int {
        PlayCalendar.number(of: date, calendar: calendar) / 100
    }

    static func adding(
        _ date: Date,
        to months: [Int: Int]?,
        days: [Int: Int],
        calendar: Calendar = DailyChallenge.calendar
    ) -> [Int: Int] {
        var counts = months ?? Dictionary(days.map { ($0.key / 100, $0.value) }, uniquingKeysWith: +)
        counts[number(of: date, calendar: calendar), default: 0] += 1
        let kept = Set(counts.keys.sorted().suffix(keptCount))
        return counts.filter { kept.contains($0.key) }
    }

    private static func month(_ offset: Int, before number: Int) -> Int {
        let total = number / 100 * 12 + number % 100 - 1 - offset
        return total / 12 * 100 + total % 12 + 1
    }
}

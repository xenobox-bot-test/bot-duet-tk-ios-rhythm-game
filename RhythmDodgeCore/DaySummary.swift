import Foundation

struct DaySummary: Equatable, Sendable {
    struct Best: Codable, Equatable, Sendable {
        let title: String
        let accuracy: Double
    }

    struct Day: Codable, Equatable, Sendable {
        let number: Int
        var plays = 0
        var accuracySum = 0.0
        var best: Best?

        var accuracy: Double {
            plays > 0 ? accuracySum / Double(plays) : 0
        }
    }

    static let closeGap = 0.005

    let today: Day
    let previous: Day?

    init?(days: [Day], on date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let number = PlayCalendar.number(of: date, calendar: calendar)
        guard let today = days.first(where: { $0.number == number }) else {
            return nil
        }
        self.today = today
        previous = days.filter { $0.number < number }.max { $0.number < $1.number }
    }

    static func adding(
        accuracy: Double,
        clearedTitle: String? = nil,
        to days: [Day],
        on date: Date,
        calendar: Calendar = DailyChallenge.calendar
    ) -> [Day] {
        let number = PlayCalendar.number(of: date, calendar: calendar)
        var day = days.first { $0.number == number } ?? Day(number: number)
        day.plays += 1
        day.accuracySum += accuracy
        if let clearedTitle, accuracy > day.best?.accuracy ?? 0 {
            day.best = Best(title: clearedTitle, accuracy: accuracy)
        }
        return Array(([day] + days.filter { $0.number != number }).prefix(2))
    }

    var text: String {
        let percent = today.accuracy.formatted(.percent.precision(.fractionLength(1)))
        return "오늘 \(today.plays.formatted())판 · 평균 \(percent)"
    }

    var bestText: String? {
        guard today.plays > 1, let best = today.best else {
            return nil
        }
        return "가장 잘한 판 \(best.title) · \(best.accuracy.formatted(.percent.precision(.fractionLength(1))))"
    }

    var changeText: String? {
        guard let previous else {
            return nil
        }
        let gap = today.accuracy - previous.accuracy
        guard abs(gap) >= Self.closeGap else {
            return "지난번과 비슷해요"
        }
        let points = (abs(gap) * 100).formatted(.number.precision(.fractionLength(1)))
        return "지난번보다 \(points)%p \(gap > 0 ? "올랐어요" : "낮아요")"
    }

    var isBetter: Bool {
        previous.map { today.accuracy - $0.accuracy >= Self.closeGap } ?? false
    }
}

import Foundation

struct WeeklyCourse: Equatable, Sendable {
    static let idPrefix = "weekly-"

    let course: Course
    let daysLeft: Int

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let today = calendar.startOfDay(for: date)
        let daysSinceMonday = (calendar.component(.weekday, from: today) + 5) % 7
        let monday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: today) ?? today
        let number = PlayCalendar.number(of: monday, calendar: calendar)
        var generator = SeededGenerator(seed: UInt64(number))
        let songs = Song.library
            .shuffled(using: &generator)
            .prefix(3)
            .sorted { $0.beatsPerMinute < $1.beatsPerMinute }
        course = Course(id: "\(Self.idPrefix)\(number)", title: "이번 주의 코스", songIDs: songs.map(\.id))
        daysLeft = 7 - daysSinceMonday
    }

    var deadlineText: String {
        daysLeft == 1 ? "오늘까지" : "\(daysLeft)일 남음"
    }
}

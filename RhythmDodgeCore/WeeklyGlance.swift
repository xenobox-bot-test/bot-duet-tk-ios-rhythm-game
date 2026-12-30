import Foundation

struct WeeklyGlance: Equatable, Sendable {
    let date: Date
    let songs: [String]
    let length: String
    let deadline: String

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let weekly = WeeklyCourse(date: date, calendar: calendar)
        self.date = date
        songs = weekly.course.songs.map(\.title)
        length = weekly.course.lengthText
        deadline = weekly.deadlineText
    }
}

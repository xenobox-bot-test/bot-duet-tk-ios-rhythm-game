import Foundation

struct DailyPick: Equatable, Sendable {
    static let reward = 50
    static let clearText = "오늘의 추천 곡을 깼어요 · 경험치 +\(reward)"

    let day: Int
    let song: Song

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        day = PlayCalendar.number(of: date, calendar: calendar)
        var generator = SeededGenerator(seed: UInt64(day) &* 31)
        song = Song.library.randomElement(using: &generator) ?? Song.library[0]
    }

    func isCleared(by result: GameResult) -> Bool {
        result.cleared && !result.isUnranked && !result.isSection && (result.song.original ?? result.song).id == song.id
    }
}

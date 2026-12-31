import Foundation

struct PickGlance: Equatable, Sendable {
    let date: Date
    let title: String
    let tempo: String
    let reward: String
    let hue: Double

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let song = DailyPick(date: date, calendar: calendar).song
        self.date = date
        title = song.title
        tempo = song.tempoText
        reward = "처음 깨면 경험치 +\(DailyPick.reward)"
        hue = song.hue
    }
}

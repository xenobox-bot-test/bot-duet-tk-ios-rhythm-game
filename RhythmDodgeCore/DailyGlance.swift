import Foundation

struct DailyGlance: Equatable, Sendable {
    let date: Date
    let difficulty: String
    let tempo: String
    let rule: String
    let detail: String
    let icon: String
    let hue: Double

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let challenge = DailyChallenge(date: date, calendar: calendar)
        self.date = date
        difficulty = challenge.difficulty.title
        tempo = challenge.song.tempoText
        rule = challenge.rule.title ?? "특별 규칙 없음"
        detail = challenge.rule.detail ?? "한 곡만 깨면 연속 기록이 이어져요"
        icon = challenge.rule.icon
        hue = challenge.song.hue
    }
}

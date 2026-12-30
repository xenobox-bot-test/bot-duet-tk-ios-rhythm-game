import Foundation

struct DailyGlance: Equatable, Sendable {
    static let days = 7
    static let link = URL(string: "rhythmdodge://daily")

    let date: Date
    let difficulty: String
    let tempo: String
    let rule: String
    let detail: String
    let hue: Double

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let challenge = DailyChallenge(date: date, calendar: calendar)
        self.date = date
        difficulty = challenge.difficulty.title
        tempo = challenge.song.tempoText
        rule = challenge.rule.title ?? "특별 규칙 없음"
        detail = challenge.rule.detail ?? "한 곡만 깨면 연속 기록이 이어져요"
        hue = challenge.song.hue
    }

    static func upcoming(from now: Date, calendar: Calendar = DailyChallenge.calendar) -> [DailyGlance] {
        let today = calendar.startOfDay(for: now)
        let later = (1..<days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        return ([now] + later).map { DailyGlance(date: $0, calendar: calendar) }
    }

    static func action(for url: URL) -> String? {
        url.scheme == link?.scheme ? url.host() : nil
    }
}

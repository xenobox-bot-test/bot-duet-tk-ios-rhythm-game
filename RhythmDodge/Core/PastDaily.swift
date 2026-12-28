import Foundation

struct PastDaily: Equatable, Identifiable, Sendable {
    static let count = DailyStreakStore.historyLength - 1

    let date: Date
    let challenge: DailyChallenge
    let isCleared: Bool

    var id: Int {
        challenge.day
    }

    var title: String {
        let parts = DailyChallenge.calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 1)월 \(parts.day ?? 1)일의 도전"
    }

    var detail: String {
        [challenge.song.tempoText, challenge.difficulty.title, challenge.rule.title]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    var song: Song {
        challenge.song.renamed(title)
    }

    static func recent(before today: Date, marks: [DailyMark]) -> [PastDaily] {
        let cleared = Set(marks.filter(\.isCleared).map(\.day))
        return (1...count).compactMap { offset in
            DailyChallenge.calendar.date(byAdding: .day, value: -offset, to: today).map { date in
                let challenge = DailyChallenge(date: date)
                return PastDaily(date: date, challenge: challenge, isCleared: cleared.contains(challenge.day))
            }
        }
    }
}

import Foundation

struct YearReview: Equatable, Sendable {
    static let shownPlays = 10

    let year: Int
    let plays: Int
    let activeMonths: Int
    let busiest: MonthlyPlays.Month

    init?(plays: [Int: Int], on date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let today = MonthlyPlays.number(of: date, calendar: calendar)
        year = today % 100 == 1 ? today / 100 - 1 : today / 100
        let shown = year
        let months = plays
            .filter { $0.key / 100 == shown && $0.value > 0 }
            .map { MonthlyPlays.Month(number: $0.key, plays: $0.value) }
            .sorted { $0.number < $1.number }
        self.plays = months.reduce(0) { $0 + $1.plays }
        activeMonths = months.count
        guard self.plays >= Self.shownPlays, let most = months.map(\.plays).max(),
              let busiest = months.last(where: { $0.plays == most }) else {
            return nil
        }
        self.busiest = busiest
    }

    var title: String {
        "\(String(year))년 돌아보기"
    }

    var busiestText: String {
        "\(busiest.title) \(busiest.plays.formatted())판"
    }

    func shareText(favorite: Song?) -> String {
        var lines = [
            "Rhythm Dodge \(title)",
            "\(plays.formatted())판을 플레이했어요. 가장 많이 한 달은 \(busiest.title)이에요."
        ]
        if let favorite {
            lines.append("가장 좋아하는 곡은 \(favorite.title)!")
        }
        return lines.joined(separator: "\n")
    }
}

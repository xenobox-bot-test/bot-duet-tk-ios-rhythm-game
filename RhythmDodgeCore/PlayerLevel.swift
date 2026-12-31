import Foundation

struct PlayerLevel: Equatable, Sendable {
    static let step = 100
    static let missionReward = 40
    static let missionBonus = 60

    let experience: Int
    let number: Int

    init(experience: Int) {
        self.experience = max(experience, 0)
        var number = 1
        while Self.threshold(of: number + 1) <= self.experience {
            number += 1
        }
        self.number = number
    }

    init(stats: PlayerStats) {
        self.init(
            experience: stats.perfects
                + 30 * stats.clears
                + 50 * stats.fullCombos
                + 20 * stats.fevers
                + 2 * stats.closeDodges
                + Self.missionReward * stats.missions
                + Self.missionBonus * stats.missionDays
                + DailyPick.reward * stats.picks
        )
    }

    static func threshold(of number: Int) -> Int {
        step * number * (number - 1) / 2
    }

    static let titles: [(level: Int, name: String)] = [
        (1, "새내기"), (5, "리듬 여행자"), (10, "박자 사냥꾼"), (20, "레인의 주인"), (30, "리듬 달인")
    ]

    var title: String {
        Self.titles.last { $0.level <= number }?.name ?? ""
    }

    var goalText: String {
        let next = "다음 레벨까지 경험치 \(remaining.formatted())"
        guard let title = Self.titles.first(where: { $0.level > number }) else {
            return next
        }
        return "\(next) · 레벨 \(title.level)에서 \(title.name)"
    }

    var text: String {
        "레벨 \(number) · \(title)"
    }

    var progress: Double {
        let start = Self.threshold(of: number)
        return Double(experience - start) / Double(Self.threshold(of: number + 1) - start)
    }

    var remaining: Int {
        Self.threshold(of: number + 1) - experience
    }

    var spokenText: String {
        "\(text), 다음 레벨까지 경험치 \(remaining.formatted())"
    }
}

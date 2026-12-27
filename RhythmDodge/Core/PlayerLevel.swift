import Foundation

struct PlayerLevel: Equatable, Sendable {
    static let step = 100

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
        )
    }

    static func threshold(of number: Int) -> Int {
        step * number * (number - 1) / 2
    }

    var title: String {
        switch number {
        case ..<5: "새내기"
        case ..<10: "리듬 여행자"
        case ..<20: "박자 사냥꾼"
        case ..<30: "레인의 주인"
        default: "리듬 달인"
        }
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

import Foundation

struct PlayerSummary: Equatable, Sendable {
    struct Item: Equatable, Sendable {
        let title: String
        let value: String
    }

    let level: PlayerLevel
    let items: [Item]

    init(stats: PlayerStats, progress: PlayerProgress) {
        level = PlayerLevel(stats: stats)
        let earned = Achievement.earned(with: stats, progress).count
        items = [
            Item(title: "클리어", value: "\(stats.clears.formatted())번"),
            Item(title: "풀콤보", value: "\(stats.fullCombos.formatted())번"),
            Item(title: "최대 콤보", value: stats.bestCombo.formatted()),
            Item(title: "업적", value: "\(earned)/\(Achievement.allCases.count)")
        ]
    }

    var shareText: String {
        let details = items.map { "\($0.title) \($0.value)" }.joined(separator: " · ")
        return "Rhythm Dodge \(level.text) · \(details)"
    }
}

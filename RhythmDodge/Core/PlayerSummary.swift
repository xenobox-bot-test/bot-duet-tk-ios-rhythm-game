import Foundation

struct PlayerSummary: Equatable, Sendable {
    struct Item: Equatable, Sendable {
        let title: String
        let value: String
    }

    let title: PlayerTitle
    let items: [Item]

    var level: PlayerLevel {
        title.level
    }

    init(stats: PlayerStats, progress: PlayerProgress, chosenTitle: String? = nil) {
        let earned = Achievement.earned(with: stats, progress)
        title = PlayerTitle(level: PlayerLevel(stats: stats), achievements: earned, chosen: chosenTitle)
        items = [
            Item(title: "클리어", value: "\(stats.clears.formatted())번"),
            Item(title: "풀콤보", value: "\(stats.fullCombos.formatted())번"),
            Item(title: "최대 콤보", value: stats.bestCombo.formatted()),
            Item(title: "업적", value: "\(earned.count)/\(Achievement.allCases.count)")
        ]
    }

    var shareText: String {
        let details = items.map { "\($0.title) \($0.value)" }.joined(separator: " · ")
        return "Rhythm Dodge \(title.text) · \(details)"
    }
}

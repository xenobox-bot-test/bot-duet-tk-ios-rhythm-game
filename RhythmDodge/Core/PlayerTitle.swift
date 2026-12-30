import Foundation

struct PlayerTitle: Equatable, Sendable {
    let level: PlayerLevel
    let achievements: [Achievement]
    var chosen: String?

    var choices: [String] {
        PlayerLevel.titles.filter { $0.level <= level.number }.map { $0.name } + achievements.map { $0.title }
    }

    var name: String {
        guard let chosen, choices.contains(chosen) else {
            return level.title
        }
        return chosen
    }

    var text: String {
        "레벨 \(level.number) · \(name)"
    }

    var spokenText: String {
        "\(text), 다음 레벨까지 경험치 \(level.remaining.formatted())"
    }
}

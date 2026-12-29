import Foundation

struct DuelNames: Equatable, Sendable {
    static let longest = 8

    private(set) var typed: [String]

    init(typed: [String] = []) {
        self.typed = Duel.players.indices.map { typed.indices.contains($0) ? typed[$0] : "" }
    }

    static func number(of player: Int) -> String {
        "\(player)번"
    }

    subscript(player: Int) -> String {
        let name = text(for: player).trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.longest)
        return name.isEmpty ? Self.number(of: player) : String(name)
    }

    func text(for player: Int) -> String {
        typed[player - 1]
    }

    mutating func name(_ player: Int, _ text: String) {
        typed[player - 1] = text
    }
}

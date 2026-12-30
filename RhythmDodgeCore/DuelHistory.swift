import Foundation

struct DuelHistory: Equatable, Sendable {
    private(set) var wins: [String: [Int]]

    init(wins: [String: [Int]] = [:]) {
        self.wins = wins.filter { $0.value.count == Duel.players.count && $0.value.allSatisfy { $0 >= 0 } }
    }

    mutating func add(winner: Int, names: DuelNames) {
        guard let pair = Self.pair(names), let place = pair.firstIndex(of: names[winner]) else {
            return
        }
        var counts = wins[Self.key(pair)] ?? [0, 0]
        counts[place] += 1
        wins[Self.key(pair)] = counts
    }

    func count(of player: Int, names: DuelNames) -> Int {
        guard let pair = Self.pair(names), let place = pair.firstIndex(of: names[player]) else {
            return 0
        }
        return wins[Self.key(pair)]?[place] ?? 0
    }

    func text(for duel: Duel) -> String? {
        let counts = Duel.players.map { count(of: $0, names: duel.names) }
        guard counts.reduce(0, +) > duel.wins.values.reduce(0, +) else {
            return nil
        }
        let sides = Duel.players.map { "\(duel.names[$0]) \(count(of: $0, names: duel.names))승" }
        return "지금까지 \(sides.joined(separator: " · "))"
    }

    private static func pair(_ names: DuelNames) -> [String]? {
        let pair = Duel.players.map { names[$0] }
        let isNamed = Duel.players.allSatisfy { names[$0] != DuelNames.number(of: $0) }
        return isNamed && pair[0] != pair[1] ? pair.sorted() : nil
    }

    private static func key(_ pair: [String]) -> String {
        pair.joined(separator: "\n")
    }
}

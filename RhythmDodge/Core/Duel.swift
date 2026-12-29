import Foundation

struct Duel: Equatable, Sendable {
    static let players = [1, 2]
    static let winsNeeded = 2

    let song: Song
    let difficulty: Difficulty
    private(set) var firstPlayer = 1
    private(set) var results: [GameResult] = []
    private(set) var wins = [1: 0, 2: 0]

    init(song: Song, difficulty: Difficulty) {
        self.song = song
        self.difficulty = difficulty
    }

    var isFinished: Bool {
        results.count == Self.players.count
    }

    var player: Int {
        results.isEmpty ? firstPlayer : Self.opponent(of: firstPlayer)
    }

    var winner: Int? {
        guard isFinished, results[0].board.score != results[1].board.score else {
            return nil
        }
        return results[0].board.score > results[1].board.score ? firstPlayer : Self.opponent(of: firstPlayer)
    }

    var champion: Int? {
        guard let winner, wins[winner, default: 0] >= Self.winsNeeded else {
            return nil
        }
        return winner
    }

    var target: FriendTarget? {
        guard !isFinished, let first = results.first else {
            return nil
        }
        return FriendTarget(score: first.board.score, player: firstPlayer)
    }

    var introText: String {
        guard let first = results.first else {
            return "\(player)번 차례 · \(difficulty.title)"
        }
        return "\(player)번 차례 · \(first.board.score.formatted())점을 넘어 보세요"
    }

    var outcomeText: String {
        guard isFinished else {
            return "이제 \(player)번 차례예요"
        }
        if let champion {
            return "\(champion)번 최종 승리!"
        }
        return winner.map { "\($0)번 승리!" } ?? "비겼어요!"
    }

    var detailText: String {
        guard isFinished else {
            return "휴대폰을 넘겨 주세요. 같은 노트가 나와요"
        }
        if let champion {
            let lost = wins[Self.opponent(of: champion), default: 0]
            return "\(wins[champion, default: 0]) 대 \(lost)\(lost == 0 ? "으로" : "로") 먼저 두 번 이겼어요"
        }
        let gap = abs(results[0].board.score - results[1].board.score)
        return gap > 0 ? "\(gap.formatted())점 차이로 이겼어요" : "점수가 똑같아요"
    }

    var seriesText: String? {
        guard wins.values.reduce(0, +) > 1 else {
            return nil
        }
        return Self.players.map { "\($0)번 \(wins[$0, default: 0])승" }.joined(separator: " · ")
    }

    func result(of player: Int) -> GameResult? {
        results.indices.first { ($0 == 0) == (player == firstPlayer) }.map { results[$0] }
    }

    mutating func add(_ result: GameResult) {
        guard !isFinished else {
            return
        }
        results.append(result)
        if let winner {
            wins[winner, default: 0] += 1
        }
    }

    func rematch() -> Duel {
        var next = Duel(song: song, difficulty: difficulty)
        next.firstPlayer = Self.opponent(of: firstPlayer)
        if champion == nil {
            next.wins = wins
        }
        return next
    }

    private static func opponent(of player: Int) -> Int {
        player == 1 ? 2 : 1
    }
}

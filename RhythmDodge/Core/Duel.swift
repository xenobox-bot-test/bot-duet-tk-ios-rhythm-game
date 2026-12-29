import Foundation

struct Duel: Equatable, Sendable {
    static let players = [1, 2]
    static let boostPercent = 20

    let song: Song
    let difficulty: Difficulty
    var names: DuelNames
    private(set) var length: DuelLength
    private(set) var firstPlayer = 1
    private(set) var boostedPlayer: Int?
    private(set) var results: [GameResult] = []
    private(set) var wins = [1: 0, 2: 0]

    init(song: Song, difficulty: Difficulty, names: DuelNames = DuelNames(), length: DuelLength = .two) {
        self.song = song
        self.difficulty = difficulty
        self.names = names
        self.length = length
    }

    var isFinished: Bool {
        results.count == Self.players.count
    }

    var player: Int {
        results.isEmpty ? firstPlayer : Self.opponent(of: firstPlayer)
    }

    var winner: Int? {
        guard isFinished, let first = points(of: 1), let second = points(of: 2), first != second else {
            return nil
        }
        return first > second ? 1 : 2
    }

    var loser: Int? {
        winner.map(Self.opponent)
    }

    func points(of player: Int) -> Int? {
        result(of: player).map { turn in
            let score = turn.board.score
            return player == boostedPlayer ? score * (100 + Self.boostPercent) / 100 : score
        }
    }

    var champion: Int? {
        guard let winner, wins[winner, default: 0] >= length.wins else {
            return nil
        }
        return winner
    }

    var target: FriendTarget? {
        guard !isFinished, let first = points(of: firstPlayer) else {
            return nil
        }
        let score = player == boostedPlayer ? ((first + 1) * 100 - 1) / (100 + Self.boostPercent) : first
        return FriendTarget(score: score, rival: names[firstPlayer])
    }

    var introText: String {
        let boost = player == boostedPlayer ? " · 점수 \(Self.boostPercent)% 더 받기" : ""
        guard let target else {
            return "\(names[player]) 차례 · \(difficulty.title)\(boost)"
        }
        return "\(names[player]) 차례 · \(target.score.formatted())점을 넘어 보세요\(boost)"
    }

    var outcomeText: String {
        guard isFinished else {
            return "이제 \(names[player]) 차례예요"
        }
        if let champion {
            return "\(names[champion]) 최종 승리!"
        }
        return winner.map { "\(names[$0]) 승리!" } ?? "비겼어요!"
    }

    var detailText: String {
        guard isFinished else {
            return "휴대폰을 넘겨 주세요. 같은 노트가 나와요"
        }
        if let champion, length != .one {
            let lost = wins[Self.opponent(of: champion), default: 0]
            return "\(wins[champion, default: 0]) 대 \(lost)\(lost == 0 ? "으로" : "로") 먼저 \(length.winsText) 이겼어요"
        }
        let gap = abs((points(of: 1) ?? 0) - (points(of: 2) ?? 0))
        return gap > 0 ? "\(gap.formatted())점 차이로 이겼어요" : "점수가 똑같아요"
    }

    var canChangeLength: Bool {
        wins.values.allSatisfy { $0 == 0 }
    }

    mutating func change(_ newLength: DuelLength) {
        if canChangeLength {
            length = newLength
        }
    }

    var seriesText: String? {
        guard wins.values.reduce(0, +) > 1 else {
            return nil
        }
        return Self.players.map { "\(names[$0]) \(wins[$0, default: 0])승" }.joined(separator: " · ")
    }

    var shareText: String? {
        guard isFinished, let first = points(of: 1), let second = points(of: 2) else {
            return nil
        }
        let lines = [
            "Rhythm Dodge 둘이서 겨루기 · \(song.title) \(difficulty.title)",
            "\(names[1]) \(first.formatted()) : \(second.formatted()) \(names[2])",
            outcomeText,
            seriesText
        ]
        return lines.compactMap { $0 }.joined(separator: "\n")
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

    func rematch(boostingLoser: Bool = false) -> Duel {
        var next = Duel(song: song, difficulty: difficulty, names: names, length: length)
        next.firstPlayer = Self.opponent(of: firstPlayer)
        next.boostedPlayer = boostingLoser ? loser ?? boostedPlayer : nil
        if champion == nil {
            next.wins = wins
        }
        return next
    }

    private static func opponent(of player: Int) -> Int {
        player == 1 ? 2 : 1
    }
}

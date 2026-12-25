import Foundation

struct HighScoreStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func best(for song: Song, difficulty: Difficulty) -> Int {
        max(defaults.integer(forKey: key(song, difficulty)), 0)
    }

    func bestRank(for song: Song, difficulty: Difficulty) -> GameResult.Rank? {
        defaults.string(forKey: rankKey(song, difficulty)).flatMap(GameResult.Rank.init(rawValue:))
    }

    func record(_ result: GameResult) -> Bool {
        recordRank(result)
        guard result.cleared, result.board.score > best(for: result.song, difficulty: result.difficulty) else {
            return false
        }
        defaults.set(result.board.score, forKey: key(result.song, result.difficulty))
        return true
    }

    private func recordRank(_ result: GameResult) {
        guard result.cleared else {
            return
        }
        if let best = bestRank(for: result.song, difficulty: result.difficulty), best >= result.rank {
            return
        }
        defaults.set(result.rank.rawValue, forKey: rankKey(result.song, result.difficulty))
    }

    private func rankKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-rank.\(song.id).\(difficulty.rawValue)"
    }

    private func key(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-score.\(song.id).\(difficulty.rawValue)"
    }
}

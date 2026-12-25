import Foundation

struct HighScoreStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func best(for song: Song, difficulty: Difficulty) -> Int {
        max(defaults.integer(forKey: key(song, difficulty)), 0)
    }

    func record(_ result: GameResult) -> Bool {
        guard result.cleared, result.board.score > best(for: result.song, difficulty: result.difficulty) else {
            return false
        }
        defaults.set(result.board.score, forKey: key(result.song, result.difficulty))
        return true
    }

    private func key(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-score.\(song.id).\(difficulty.rawValue)"
    }
}

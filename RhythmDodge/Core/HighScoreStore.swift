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

    func rankOverview(for song: Song) -> RankOverview {
        RankOverview(ranks: Difficulty.allCases.map { bestRank(for: song, difficulty: $0) })
    }

    func hasFullCombo(for song: Song, difficulty: Difficulty) -> Bool {
        defaults.bool(forKey: fullComboKey(song, difficulty))
    }

    func comboBadge(for song: Song, difficulty: Difficulty) -> ComboBadge? {
        if defaults.bool(forKey: allPerfectKey(song, difficulty)) {
            return .allPerfect
        }
        return hasFullCombo(for: song, difficulty: difficulty) ? .fullCombo : nil
    }

    func pace(for song: Song, difficulty: Difficulty) -> ScorePace? {
        guard let scores = defaults.array(forKey: paceKey(song, difficulty)) as? [Int], !scores.isEmpty else {
            return nil
        }
        return ScorePace(scores: scores)
    }

    func farthestPercent(for song: Song, difficulty: Difficulty) -> Int? {
        let percent = defaults.integer(forKey: farthestKey(song, difficulty))
        return percent > 0 ? min(percent, 99) : nil
    }

    func record(_ result: GameResult) -> Bool {
        recordRank(result)
        recordFarthest(result)
        if result.comboBadge == .allPerfect {
            defaults.set(true, forKey: allPerfectKey(result.song, result.difficulty))
        }
        if result.isFullCombo {
            defaults.set(true, forKey: fullComboKey(result.song, result.difficulty))
        }
        guard result.cleared, result.board.score > best(for: result.song, difficulty: result.difficulty) else {
            return false
        }
        defaults.set(result.board.score, forKey: key(result.song, result.difficulty))
        defaults.set(result.pace.scores, forKey: paceKey(result.song, result.difficulty))
        return true
    }

    func best(for course: Course, difficulty: Difficulty) -> Int {
        max(defaults.integer(forKey: key(course, difficulty)), 0)
    }

    func record(_ run: CourseRun) -> Bool {
        guard run.isCleared, !run.isUnranked, run.total > best(for: run.course, difficulty: run.difficulty) else {
            return false
        }
        defaults.set(run.total, forKey: key(run.course, run.difficulty))
        return true
    }

    func forgetDailies(except song: Song) {
        let keys = defaults.dictionaryRepresentation().keys
        for key in keys where key.contains(".daily-") && !key.contains(".\(song.id).") {
            defaults.removeObject(forKey: key)
        }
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

    private func recordFarthest(_ result: GameResult) {
        guard let percent = result.reachedPercent,
              percent > farthestPercent(for: result.song, difficulty: result.difficulty) ?? 0 else {
            return
        }
        defaults.set(percent, forKey: farthestKey(result.song, result.difficulty))
    }

    private func key(_ course: Course, _ difficulty: Difficulty) -> String {
        "course-best.\(course.id).\(difficulty.rawValue)"
    }

    private func farthestKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "farthest-percent.\(song.id).\(difficulty.rawValue)"
    }

    private func paceKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-pace.\(song.id).\(difficulty.rawValue)"
    }

    private func allPerfectKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "all-perfect.\(song.id).\(difficulty.rawValue)"
    }

    private func fullComboKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "full-combo.\(song.id).\(difficulty.rawValue)"
    }

    private func rankKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-rank.\(song.id).\(difficulty.rawValue)"
    }

    private func key(_ song: Song, _ difficulty: Difficulty) -> String {
        "best-score.\(song.id).\(difficulty.rawValue)"
    }
}

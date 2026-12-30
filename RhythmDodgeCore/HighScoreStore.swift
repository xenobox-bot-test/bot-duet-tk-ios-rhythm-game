import Foundation

struct HighScoreStore {
    private static let endlessKey = "endless-best-seconds"
    private static let endlessRunsKey = "endless-top-runs"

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

    func mistakes(in song: Song, difficulty: Difficulty) -> MistakeMap? {
        guard let data = defaults.data(forKey: mistakesKey(song, difficulty)),
              let map = try? JSONDecoder().decode(MistakeMap.self, from: data), map.isUsable else {
            return nil
        }
        return map
    }

    func addMistakes(at times: [TimeInterval], in song: Song, difficulty: Difficulty) {
        guard SavedRunStore.keepsRuns(of: song) else {
            return
        }
        var map = mistakes(in: song, difficulty: difficulty) ?? MistakeMap()
        map.add(times, in: song.length)
        guard let data = try? JSONEncoder().encode(map) else {
            return
        }
        defaults.set(data, forKey: mistakesKey(song, difficulty))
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

    func topRuns(for song: Song, difficulty: Difficulty) -> [RankedRun] {
        if let data = defaults.data(forKey: topRunsKey(song, difficulty)),
           let runs = try? JSONDecoder().decode([RankedRun].self, from: data) {
            return runs
        }
        let score = best(for: song, difficulty: difficulty)
        guard score > 0 else {
            return []
        }
        return [RankedRun(score: score, rank: bestRank(for: song, difficulty: difficulty)?.rawValue ?? "", date: nil)]
    }

    func addRun(_ result: GameResult, on date: Date) -> Int? {
        guard result.cleared else {
            return nil
        }
        let run = RankedRun(score: result.board.score, rank: result.rank.rawValue, date: date)
        let (runs, place) = RankedRun.insert(run, into: topRuns(for: result.song, difficulty: result.difficulty))
        defaults.set(try? JSONEncoder().encode(runs), forKey: topRunsKey(result.song, result.difficulty))
        return place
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

    var bestEndlessSeconds: Int {
        max(defaults.integer(forKey: Self.endlessKey), 0)
    }

    var topEndlessRuns: [RankedRun] {
        if let data = defaults.data(forKey: Self.endlessRunsKey),
           let runs = try? JSONDecoder().decode([RankedRun].self, from: data) {
            return runs
        }
        let seconds = bestEndlessSeconds
        return seconds > 0 ? [RankedRun(score: seconds, rank: Endless.rank(for: seconds).rawValue, date: nil)] : []
    }

    func addEndlessRun(seconds: Int, on date: Date) -> Int? {
        let run = RankedRun(score: seconds, rank: Endless.rank(for: seconds).rawValue, date: date)
        let (runs, place) = RankedRun.insert(run, into: topEndlessRuns)
        defaults.set(try? JSONEncoder().encode(runs), forKey: Self.endlessRunsKey)
        return place
    }

    func recordEndless(seconds: Int) -> Bool {
        guard seconds > bestEndlessSeconds else {
            return false
        }
        defaults.set(seconds, forKey: Self.endlessKey)
        return true
    }

    func best(for course: Course, difficulty: Difficulty) -> Int {
        max(defaults.integer(forKey: key(course, difficulty)), 0)
    }

    func record(_ run: CourseRun) -> Bool {
        guard run.course.keepsRecord, run.countsAsClear, run.total > best(for: run.course, difficulty: run.difficulty) else {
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

    func forgetWeeklies(except course: Course) {
        let prefix = "course-best.\(WeeklyCourse.idPrefix)"
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix(prefix) && !key.hasPrefix("course-best.\(course.id).") {
            defaults.removeObject(forKey: key)
        }
    }

    func hasRecords(of song: Song) -> Bool {
        recordKeys(of: song).contains { defaults.object(forKey: $0) != nil }
    }

    func forget(_ song: Song) {
        recordKeys(of: song).forEach { defaults.removeObject(forKey: $0) }
    }

    private func recordKeys(of song: Song) -> [String] {
        var keys: [String] = []
        for version in [song, song.turbo].compactMap({ $0 }) {
            for difficulty in Difficulty.allCases {
                keys.append(key(version, difficulty))
                keys.append(rankKey(version, difficulty))
                keys.append(paceKey(version, difficulty))
                keys.append(topRunsKey(version, difficulty))
                keys.append(farthestKey(version, difficulty))
                keys.append(fullComboKey(version, difficulty))
                keys.append(allPerfectKey(version, difficulty))
                keys.append(mistakesKey(version, difficulty))
            }
        }
        return keys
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

    private func mistakesKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "mistakes.\(song.id).\(difficulty.rawValue)"
    }

    private func topRunsKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "top-runs.\(song.id).\(difficulty.rawValue)"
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

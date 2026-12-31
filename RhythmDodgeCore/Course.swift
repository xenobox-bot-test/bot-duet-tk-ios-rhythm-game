import Foundation

struct Course: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let songIDs: [String]

    var songs: [Song] {
        songIDs.compactMap { id in Song.library.first { $0.id == id } }
    }

    var lengthText: String {
        let seconds = songs.reduce(0) { $0 + $1.length }
        return "\(songs.count)곡 · 약 \(max(Int((seconds / 60).rounded()), 1))분"
    }

    var keepsRecord: Bool {
        ![TimeCourse.idPrefix, WeakCourse.idPrefix, PinnedCourse.idPrefix].contains { id.hasPrefix($0) }
    }

    static let library: [Course] = [
        Course(id: "stroll", title: "산책 코스", songIDs: ["dawn-walk", "neon-run", "summer-rain"]),
        Course(id: "sprint", title: "질주 코스", songIDs: ["midnight-drive", "last-train", "red-wave"]),
        Course(id: "storm", title: "폭풍 코스", songIDs: ["last-train", "red-wave", "star-storm"]),
        Course(id: "weather", title: "날씨 코스", songIDs: ["seaside", "summer-rain", "thunder"]),
        Course(id: "waltz", title: "왈츠 코스", songIDs: ["moon-waltz", "seaside", "carousel"]),
        Course(id: "night", title: "밤하늘 코스", songIDs: ["firefly", "midnight-drive", "fireworks"]),
        Course(id: "instruments", title: "악기 코스", songIDs: ["firefly", "market", "cathedral"]),
        Course(id: "winter", title: "겨울 코스", songIDs: ["snowy-night", "cathedral", "last-train"]),
        Course(id: "northern", title: "북쪽 하늘 코스", songIDs: ["snowy-night", "aurora", "star-storm"]),
        Course(id: "new-year", title: "새해 코스", songIDs: ["sunrise", "market", "fireworks"]),
        Course(
            id: "marathon",
            title: "마라톤 코스",
            songIDs: ["dawn-walk", "seaside", "neon-run", "market", "last-train", "fireworks", "star-storm"]
        )
    ]
}

struct CourseRun: Equatable, Sendable {
    static let restHealing = 20

    let course: Course
    let difficulty: Difficulty
    private(set) var results: [GameResult] = []
    private(set) var continues = 0
    private var isRested = false
    var best = 0
    var isNewRecord = false
    var courseAchievements: [Achievement] = []

    init(course: Course, difficulty: Difficulty) {
        self.course = course
        self.difficulty = difficulty
    }

    var total: Int {
        results.reduce(0) { $0 + $1.board.score }
    }

    var isCleared: Bool {
        results.count == course.songs.count && results.allSatisfy(\.cleared)
    }

    var isUnranked: Bool {
        results.contains(where: \.isUnranked)
    }

    var countsAsClear: Bool {
        isCleared && !isUnranked && continues == 0
    }

    var canContinue: Bool {
        results.last?.cleared == false
    }

    func continued() -> CourseRun {
        guard canContinue else {
            return self
        }
        var run = self
        run.results.removeLast()
        run.continues += 1
        run.isRested = true
        return run
    }

    var averageAccuracy: Double? {
        results.isEmpty ? nil : results.reduce(0) { $0 + $1.board.accuracy } / Double(results.count)
    }

    var rewardText: String? {
        Achievement.rewardText(
            for: results.flatMap(\.newAchievements) + courseAchievements,
            results.flatMap(\.unlockedSkins),
            missions: results.flatMap(\.finishedMissions),
            finishesAll: results.contains(where: \.finishesAllMissions)
        )
    }

    var newLevel: PlayerLevel? {
        results.compactMap(\.newLevel).last
    }

    var nextSong: Song? {
        guard results.allSatisfy(\.cleared), results.count < course.songs.count else {
            return nil
        }
        return course.songs[results.count]
    }

    var health: Int {
        guard !isRested, let last = results.last else {
            return ScoreBoard.maximumHealth
        }
        return min(last.board.health + Self.restHealing, ScoreBoard.maximumHealth)
    }

    var stepText: String {
        "\(course.title) \(min(results.count + 1, course.songs.count))/\(course.songs.count) · \(difficulty.title)"
    }

    var introText: String {
        guard let last = results.last else {
            return stepText
        }
        return "\(stepText)\n앞 곡 \(last.rank.rawValue)등급 · 체력 \(health)에서 시작"
    }

    var recordText: String {
        if isUnranked {
            return "실패 없이 하기 · 기록 안 됨"
        }
        if continues > 0 {
            return isCleared ? "\(continues)번 이어서 완주 · 기록 안 됨" : "이어서 하는 중 · 기록 안 됨"
        }
        if !course.keepsRecord {
            return isCleared ? "\(course.title) 완주!" : "다음에는 끝까지 가 봐요"
        }
        if !isCleared {
            return "\(course.songs.count)곡을 모두 깨야 기록돼요"
        }
        return isNewRecord ? "신기록!" : "최고 점수 \(best.formatted())"
    }

    var shareText: String {
        let songs = results
            .map { "\($0.song.title) \($0.rank.rawValue)" }
            .joined(separator: ", ")
        let outcome = isCleared ? "완주" : "\(results.filter(\.cleared).count)/\(course.songs.count)곡"
        let text = "Rhythm Dodge \(course.title)(\(difficulty.title)) \(outcome) · \(total.formatted())점 · \(songs)"
        if isUnranked {
            return "\(text) · 실패 없이 하기"
        }
        return continues > 0 ? "\(text) · \(continues)번 이어 하기" : text
    }

    var weakestSong: Song? {
        guard results.count > 1,
              let weakest = results.min(by: { $0.board.accuracy < $1.board.accuracy }),
              weakest.rank != .s else {
            return nil
        }
        return weakest.song
    }

    mutating func add(_ result: GameResult) {
        results.append(result)
        isRested = false
    }
}

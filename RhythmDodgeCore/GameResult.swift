import Foundation

enum ComboBadge: String, Sendable {
    case fullCombo = "풀콤보"
    case allPerfect = "올 퍼펙트"
}

struct GameResult: Equatable, Sendable {
    enum Rank: String, CaseIterable, Comparable, Sendable {
        case s = "S"
        case a = "A"
        case b = "B"
        case c = "C"
        case failed = "F"

        private var level: Int {
            switch self {
            case .s: 4
            case .a: 3
            case .b: 2
            case .c: 1
            case .failed: 0
            }
        }

        var next: Rank? {
            switch self {
            case .s: nil
            case .a: .s
            case .b: .a
            case .c: .b
            case .failed: .c
            }
        }

        var requiredAccuracy: Double {
            switch self {
            case .s: 0.95
            case .a: 0.85
            case .b: 0.7
            case .c, .failed: 0
            }
        }

        static func < (left: Rank, right: Rank) -> Bool {
            left.level < right.level
        }
    }

    static let easierSuggestionLimit = 60
    static let nearMistakes = 3
    static let nearGoods = 5
    static let untouchedMinimum = 10

    let song: Song
    let difficulty: Difficulty
    let cleared: Bool
    let board: ScoreBoard
    var progress = 1.0
    var pace = ScorePace()
    var previousPace: ScorePace?
    var previousPercent: Int?
    var previousBest = 0
    var best = 0
    var isNewRecord = false
    var topRuns: [RankedRun] = []
    var place: Int?
    var isUnranked = false
    var challenges: [PlayChallenge] = []
    var isSection = false
    var sectionStart: TimeInterval?
    var sectionRate = 1.0
    var isChosenPart = false
    var cleanRuns = 0
    var survivedSeconds: Int?
    var bestSeconds = 0
    var unlockedSkins: [PlayerSkin] = []
    var newAchievements: [Achievement] = []
    var closeAchievement: AchievementProgress?
    var finishedMissions: [DailyMission] = []
    var finishesAllMissions = false
    var nextMission: MissionStatus?
    var newLevel: PlayerLevel?
    var usualAccuracy: Double?
    var previousCombo: Int?
    var target: FriendTarget?
    var strongerRival: Rank?
    var beatsComputer: Bool?
    var computerRecord: String?
    var reachesWeeklyGoal = false
    var dayStreakText: String?
    var holiday: Holiday?
    var clearsPick = false
    var isFirstClear = false
    var songPlays = 0
    var restMinutes: Int?

    var outcomeText: String {
        guard !isSection else {
            return "연습 끝"
        }
        if let survivedSeconds {
            return "\(Endless.timeText(survivedSeconds)) 버텼어요"
        }
        return cleared ? "클리어" : "실패"
    }

    var canKeepMemo: Bool {
        let original = song.original ?? song
        return Song.library.contains { $0.id == original.id }
    }

    var subtitle: String {
        survivedSeconds == nil ? "\(song.title) · \(difficulty.title)" : song.title
    }

    var accuracyChangeText: String? {
        guard let usualAccuracy else {
            return nil
        }
        let points = ((board.accuracy - usualAccuracy) * 100).rounded()
        if points == 0 {
            return "정확도가 최근 \(PlayerStats.usualCount)판 평균과 같아요"
        }
        return "정확도가 최근 \(PlayerStats.usualCount)판 평균보다 \(Int(abs(points)))%p \(points > 0 ? "높아요" : "낮아요")"
    }

    var isFullCombo: Bool {
        cleared
            && board.hitCount > 0
            && board.count(of: .miss) == 0
            && board.obstacleHits == 0
            && board.brokenHolds == 0
    }

    var comboBadge: ComboBadge? {
        guard isFullCombo else {
            return nil
        }
        return board.count(of: .good) == 0 ? .allPerfect : .fullCombo
    }

    var narrowClearText: String? {
        guard cleared, !isSection, !isUnranked, survivedSeconds == nil,
              (1...ScoreBoard.dangerHealth).contains(board.lowestHealth) else {
            return nil
        }
        return "체력이 \(board.lowestHealth)까지 떨어졌는데도 버텨 냈어요!"
    }

    var isUntouched: Bool {
        cleared && !isSection && !isUnranked && survivedSeconds == nil
            && board.obstacleHits == 0
            && board.blockedObstacles == 0
            && board.dodgedObstacles >= Self.untouchedMinimum
    }

    var untouchedText: String? {
        isUntouched && !isFullCombo ? "장애물 \(board.dodgedObstacles.formatted())개를 모두 피했어요!" : nil
    }

    var firstClearText: String? {
        guard isFirstClear, cleared, !isSection, !isUnranked, survivedSeconds == nil, canKeepMemo else {
            return nil
        }
        guard songPlays > 1 else {
            return "이 곡을 첫 판에 바로 깼어요!"
        }
        return "\(difficulty.title) 첫 클리어! 이 곡 \(songPlays.formatted())번째 판이에요"
    }

    var breaksComboRecord: Bool {
        guard !isUnranked else {
            return false
        }
        var record = ComboRecord(best: previousCombo)
        return record.breaks(at: board.maxCombo)
    }

    var hasNews: Bool {
        rewardText != nil || newLevel != nil || restMinutes != nil
    }

    var deservesCelebration: Bool {
        !newAchievements.isEmpty
            || !finishedMissions.isEmpty
            || newLevel != nil
            || !isUnranked && (isNewRecord || breaksComboRecord || isFullCombo || isFarthest || !unlockedSkins.isEmpty)
    }

    var confettiCount: Int {
        guard !isUnranked else {
            return 0
        }
        if let comboBadge {
            return comboBadge == .allPerfect ? 120 : 80
        }
        if isNewRecord && (cleared || survivedSeconds != nil) {
            return 40
        }
        return holidayText == nil ? 0 : Holiday.confettiCount
    }

    static let playOnSeconds = 7

    var canPlayOn: Bool {
        cleared && !isSection && !isUnranked && survivedSeconds == nil
    }

    var holidayText: String? {
        cleared && !isSection && !isUnranked ? holiday?.clearText : nil
    }

    var rewardText: String? {
        let reward = Achievement.rewardText(for: newAchievements, unlockedSkins, missions: finishedMissions, finishesAll: finishesAllMissions)
        guard reachesWeeklyGoal else {
            return reward
        }
        return ["이번 주 목표 달성", reward].compactMap { $0 }.joined(separator: " · ")
    }

    var paceComparison: PaceComparison? {
        PaceComparison(current: pace, best: previousPace)
    }

    var reachedPercent: Int? {
        cleared || survivedSeconds != nil ? nil : min(max(Int(progress * 100), 0), 99)
    }

    var suggestedDifficulty: Difficulty? {
        guard !isUnranked, Song.library.contains(song) else {
            return nil
        }
        if let reachedPercent {
            return !board.rules.endsOnMistake && reachedPercent < Self.easierSuggestionLimit ? difficulty.easier : nil
        }
        return rank == .s ? difficulty.harder : nil
    }

    var suggestedRate: Double? {
        isSection ? PracticeSpeed.next(after: sectionRate, playedWell: PracticeSpeed.isGood(board)) : nil
    }

    var practiceLane: Lane? {
        isSection || survivedSeconds != nil ? nil : board.weakLane?.lane
    }

    var practiceObstacle: ObstacleTrouble? {
        isSection ? nil : board.hardestObstacle
    }

    var suggestedTurbo: Song? {
        !isUnranked && cleared && rank >= .a ? song.turbo : nil
    }

    var recordText: String {
        if isSection {
            return "구간 연습 · 기록 안 됨"
        }
        if isUnranked {
            return "실패 없이 하기 · 기록 안 됨"
        }
        if survivedSeconds != nil {
            return isNewRecord ? "신기록!" : "최고 기록 \(Endless.timeText(bestSeconds))"
        }
        if !cleared, best == 0 {
            return isFarthest ? "지금까지 가장 멀리 갔어요!" : "가장 멀리 간 기록 \(previousPercent ?? 0)%"
        }
        if isNewRecord {
            return previousBest > 0 ? "신기록! +\((board.score - previousBest).formatted())점" : "신기록!"
        }
        let gap = best - board.score
        let text = "최고 점수 \(best.formatted())"
        return cleared && gap > 0 ? "\(text) · \(gap.formatted())점 차이" : text
    }

    var isFarthest: Bool {
        guard !isUnranked, best == 0, let reachedPercent else {
            return false
        }
        return reachedPercent > (previousPercent ?? 0)
    }

    var timingSummary: String? {
        guard let offset = board.averageOffset else {
            return nil
        }
        let milliseconds = Int((offset * 1000).rounded())
        switch milliseconds {
        case 0: return "정확함"
        case ..<0: return "\(-milliseconds)ms 빠름"
        default: return "\(milliseconds)ms 느림"
        }
    }

    var summaryText: String {
        let accuracy = board.accuracy.formatted(.percent.precision(.fractionLength(1)))
        return "정확도 \(accuracy) · 최대 \(board.maxCombo)콤보\(breaksComboRecord ? " 신기록!" : "")"
    }

    var nextRankText: String? {
        guard cleared, survivedSeconds == nil else {
            return nil
        }
        guard let next = rank.next else {
            return nextBadgeText
        }
        let missing = next.requiredAccuracy - board.accuracy
        guard missing > 0 else {
            return "장애물에 한 번도 안 부딪히면 \(next.rawValue)등급이에요"
        }
        let points = max((missing * 1000).rounded(.up) / 10, 0.1)
        let dodging = next == .s && board.obstacleHits > 0 ? ", 부딪히지 않기" : ""
        return "\(next.rawValue)등급까지 정확도 \(points.formatted(.number.precision(.fractionLength(1))))%p\(dodging)"
    }

    private var nextBadgeText: String? {
        if (1...Self.nearMistakes).contains(board.mistakes) {
            return "실수 \(board.mistakes)번만 줄이면 풀콤보예요"
        }
        let goods = board.count(of: .good)
        guard isFullCombo, (1...Self.nearGoods).contains(goods) else {
            return nil
        }
        return "Good \(goods)개만 Perfect로 바꾸면 올 퍼펙트예요"
    }

    var cardDetail: String {
        let text = "\(survivedSeconds == nil ? difficulty.title : outcomeText) · \(summaryText)"
        if isUnranked {
            return "\(text)\n\(isSection ? "구간 연습" : "실패 없이 하기")"
        }
        let first: String? = firstClearText == nil ? nil : songPlays > 1 ? "첫 클리어" : "첫 판에 클리어"
        let extra = [first, PlayChallenge.text(for: challenges), reachedPercent.map { "곡의 \($0)%까지" }].compactMap { $0 }
        return extra.isEmpty ? text : "\(text)\n\(extra.joined(separator: " · "))"
    }

    var shareText: String {
        [shareSummary, dailyStrip, WordSong.invitation(for: song)].compactMap { $0 }.joined(separator: "\n")
    }

    private var dailyStrip: String? {
        guard !isUnranked else {
            return nil
        }
        return ShareStrip.dateText(for: song).map { date in
            "\(date) \(ShareStrip.blocks(for: board.timeline.map(\.judgement), progress: cleared ? 1 : progress))"
        }
    }

    private var shareSummary: String {
        let accuracy = board.accuracy.formatted(.percent.precision(.fractionLength(1)))
        let used = PlayChallenge.text(for: challenges).map { " · \($0)" } ?? ""
        let detail = survivedSeconds == nil ? "(\(difficulty.title)\(used))" : " \(outcomeText)\(used)"
        let text = "Rhythm Dodge \(song.title)\(detail) \(board.score.formatted())점 · \(rank.rawValue)등급 · 정확도 \(accuracy)"
        if isUnranked {
            return "\(text) · \(isSection ? "구간 연습" : "실패 없이 하기")"
        }
        if let reachedPercent {
            return "\(text) · 곡의 \(reachedPercent)%까지"
        }
        return comboBadge.map { "\(text) · \($0.rawValue)" } ?? text
    }

    var rank: Rank {
        if let survivedSeconds {
            return Endless.rank(for: survivedSeconds)
        }
        guard cleared else {
            return .failed
        }
        return board.rank
    }
}

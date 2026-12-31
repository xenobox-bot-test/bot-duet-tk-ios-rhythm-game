enum Achievement: String, CaseIterable, Identifiable, Sendable {
    case firstClear
    case regular
    case combo
    case fullCombo
    case flawless
    case perfects
    case topRanks
    case closeDodges
    case streak
    case hour
    case fevers
    case course
    case courses
    case endless
    case endurance
    case turbo
    case turbos
    case hidden
    case hiddens
    case shuffled
    case perfectStreak
    case holds
    case bonusNotes
    case strict
    case missionDays
    case computer
    case narrow
    case picks
    case habit
    case untouched

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstClear: "첫 클리어"
        case .regular: "단골손님"
        case .combo: "끊기지 않는 흐름"
        case .fullCombo: "흠잡을 데 없음"
        case .flawless: "풀콤보 장인"
        case .perfects: "정확한 손끝"
        case .topRanks: "S등급 수집가"
        case .closeDodges: "간발의 차"
        case .streak: "일주일 개근"
        case .hour: "한 시간의 리듬"
        case .fevers: "식지 않는 열기"
        case .course: "첫 완주"
        case .courses: "코스 마스터"
        case .endless: "버티기 시작"
        case .endurance: "지치지 않는 손"
        case .turbo: "한 박자 더 빠르게"
        case .turbos: "바람보다 빠르게"
        case .hidden: "박자만 믿고"
        case .hiddens: "눈 감고도 훤히"
        case .shuffled: "처음 보는 길"
        case .perfectStreak: "한 치도 어긋남 없이"
        case .holds: "끝까지 꾹"
        case .bonusNotes: "보물찾기"
        case .strict: "빈틈없는 손끝"
        case .missionDays: "하루를 꽉 채워"
        case .computer: "기계보다 정확하게"
        case .narrow: "벼랑 끝에서"
        case .picks: "오늘은 이 곡"
        case .habit: "몸에 밴 박자"
        case .untouched: "옷깃도 안 스치고"
        }
    }

    var requirement: String {
        switch self {
        case .firstClear: "곡 1번 클리어"
        case .regular: "곡 50번 클리어"
        case .combo: "한 판에서 100콤보"
        case .fullCombo: "풀콤보 1번"
        case .flawless: "풀콤보 10번"
        case .perfects: "Perfect 1000개"
        case .topRanks: "S등급 5번"
        case .closeDodges: "아슬아슬하게 100번 피하기"
        case .streak: "오늘의 도전 7일 연속"
        case .hour: "60분 플레이"
        case .fevers: "피버 30번"
        case .course: "코스 1번 완주"
        case .courses: "코스 10번 완주"
        case .endless: "끝없는 도전에서 60초 버티기"
        case .endurance: "끝없는 도전에서 180초 버티기"
        case .turbo: "터보 곡 1번 클리어"
        case .turbos: "터보 곡 15번 클리어"
        case .hidden: "노트 숨기고 1번 클리어"
        case .hiddens: "노트 숨기고 15번 클리어"
        case .shuffled: "노트 섞고 10번 클리어"
        case .perfectStreak: "한 판에서 Perfect 40번 연속"
        case .holds: "길게 200번 누르기"
        case .bonusNotes: "하트·방패·번개 150개 치기"
        case .strict: "엄격한 판정으로 5번 클리어"
        case .missionDays: "하루 미션을 모두 끝낸 날 10일"
        case .computer: "컴퓨터에게 10번 이기기"
        case .narrow: "체력 \(ScoreBoard.dangerHealth) 이하에서 살아나 5번 클리어"
        case .picks: "오늘의 추천 곡 7일 깨기"
        case .habit: "14일 이어서 플레이"
        case .untouched: "장애물을 모두 피하고 10번 클리어"
        }
    }

    var icon: String {
        switch self {
        case .firstClear: "flag.fill"
        case .regular: "music.note.list"
        case .combo: "flame.fill"
        case .fullCombo: "checkmark.seal.fill"
        case .flawless: "crown.fill"
        case .perfects: "star.fill"
        case .topRanks: "trophy.fill"
        case .closeDodges: "wind"
        case .streak: "calendar"
        case .hour: "clock.fill"
        case .fevers: "bolt.fill"
        case .course: "flag.checkered"
        case .courses: "medal.fill"
        case .endless: "infinity"
        case .endurance: "infinity.circle.fill"
        case .turbo: "hare.fill"
        case .turbos: "tornado"
        case .hidden: "eye.slash.fill"
        case .hiddens: "moon.stars.fill"
        case .shuffled: "shuffle"
        case .perfectStreak: "sparkles"
        case .holds: "hand.point.up.left.fill"
        case .bonusNotes: "gift.fill"
        case .strict: "ruler.fill"
        case .missionDays: "checklist.checked"
        case .computer: "cpu"
        case .narrow: "heart.fill"
        case .picks: "star.circle.fill"
        case .habit: "calendar.badge.checkmark"
        case .untouched: "figure.run"
        }
    }

    var target: Int {
        switch self {
        case .firstClear, .fullCombo, .course, .turbo, .hidden: 1
        case .habit: 14
        case .turbos, .hiddens: 15
        case .topRanks, .strict, .narrow: 5
        case .streak, .picks: 7
        case .flawless, .courses, .shuffled, .missionDays, .computer, .untouched: 10
        case .fevers: 30
        case .endless: 60
        case .endurance: 180
        case .perfectStreak: 40
        case .holds: 200
        case .bonusNotes: 150
        case .regular: 50
        case .hour: 60
        case .combo, .closeDodges: 100
        case .perfects: 1000
        }
    }

    func count(in stats: PlayerStats, _ progress: PlayerProgress) -> Int {
        let count = switch self {
        case .firstClear, .regular: progress.clears
        case .combo: stats.bestCombo
        case .fullCombo, .flawless: stats.fullCombos
        case .perfects: stats.perfects
        case .topRanks: progress.topRanks
        case .closeDodges: stats.closeDodges
        case .streak: progress.bestStreak
        case .hour: Int(stats.seconds / 60)
        case .fevers: stats.fevers
        case .course, .courses: stats.courseClears
        case .endless, .endurance: stats.longestEndless
        case .turbo, .turbos: stats.turboClears
        case .hidden, .hiddens: stats.hiddenClears
        case .shuffled: stats.shuffledClears
        case .perfectStreak: stats.bestPerfectStreak
        case .holds: stats.holds
        case .bonusNotes: stats.bonusNotes
        case .strict: stats.strictClears
        case .missionDays: stats.missionDays
        case .computer: stats.computerWins
        case .narrow: stats.narrowClears
        case .picks: stats.picks
        case .habit: stats.bestDayStreak
        case .untouched: stats.untouchedClears
        }
        return min(count, target)
    }

    static func rewardText(
        for achievements: [Achievement],
        _ skins: [PlayerSkin],
        missions: [DailyMission] = [],
        finishesAll: Bool = false
    ) -> String? {
        let bonus = finishesAll ? ", 오늘 미션 끝! 경험치 +\(PlayerLevel.missionBonus)" : ""
        let missionText = missions.isEmpty ? nil : "미션 \(missions.count)개 완료\(bonus)"
        let achievementText: String? = switch achievements.count {
        case 0: nil
        case 1: "새 업적: \(achievements[0].title)"
        default: "새 업적 \(achievements.count)개"
        }
        let skinText = skins.isEmpty ? nil : "새 모양: \(skins.map(\.title).joined(separator: ", "))"
        let parts = [missionText, achievementText, skinText].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    static func closest(
        before: (stats: PlayerStats, progress: PlayerProgress),
        after: (stats: PlayerStats, progress: PlayerProgress)
    ) -> AchievementProgress? {
        allCases
            .map { achievement in
                (
                    old: achievement.count(in: before.stats, before.progress),
                    new: AchievementProgress(
                        achievement: achievement,
                        count: achievement.count(in: after.stats, after.progress)
                    )
                )
            }
            .filter { $0.new.count > $0.old && $0.new.isClose }
            .map(\.new)
            .max { $0.ratio < $1.ratio }
    }

    static func nearestFirst(with stats: PlayerStats, _ progress: PlayerProgress) -> [Achievement] {
        let earned = Self.earned(with: stats, progress)
        let waiting = allCases
            .filter { !earned.contains($0) }
            .enumerated()
            .map { index, achievement in
                let count = achievement.count(in: stats, progress)
                return (index: index, progress: AchievementProgress(achievement: achievement, count: count))
            }
            .sorted { ($1.progress.ratio, $0.index) < ($0.progress.ratio, $1.index) }
            .map { $0.progress.achievement }
        return waiting + earned
    }

    static func earned(with stats: PlayerStats, _ progress: PlayerProgress) -> [Achievement] {
        allCases.filter { $0.count(in: stats, progress) >= $0.target }
    }
}

struct AchievementProgress: Equatable, Sendable {
    static let closeRatio = 0.7

    let achievement: Achievement
    let count: Int

    var ratio: Double {
        Double(count) / Double(achievement.target)
    }

    var isClose: Bool {
        count < achievement.target && ratio >= Self.closeRatio
    }

    var text: String {
        "\(achievement.title) \(count.formatted())/\(achievement.target.formatted()) · \(achievement.requirement)"
    }
}

import Foundation

struct TimingPoint: Equatable, Sendable {
    let time: TimeInterval
    let judgement: Judgement
    let offset: TimeInterval?
    var lane: Lane?
}

struct ScoreBoard: Equatable, Sendable {
    static let maximumHealth = 100
    static let dangerHealth = 30
    static let heartHealing = 15
    static let closeDodgePoints = 500
    static let holdPoints = 1000
    static let shownCombo = 5
    static let milestoneInterval = 50
    static let feverTarget = 40
    static let feverDuration: TimeInterval = 8
    static let feverBonus = 2
    static let boltCharge = 20
    static let shownPerfectStreak = 5
    static let boltExtension: TimeInterval = 2

    let rules: GameRules
    private(set) var score = 0
    private(set) var combo = 0
    private(set) var maxCombo = 0
    private(set) var perfectStreak = 0
    private(set) var bestPerfectStreak = 0
    private(set) var health: Int {
        didSet {
            lowestHealth = min(lowestHealth, health)
        }
    }
    private(set) var lowestHealth: Int
    private(set) var obstacleHits = 0
    private(set) var obstacleHitsByGuide: [NoteGuide: Int] = [:]
    private(set) var blockedObstacles = 0
    private(set) var dodgedObstacles = 0
    private(set) var closeDodges = 0
    private(set) var completedHolds = 0
    private(set) var brokenHolds = 0
    private(set) var bonusNotes = 0
    private(set) var counts: [Judgement: Int] = [:]
    private(set) var earlyCount = 0
    private(set) var lateCount = 0
    private var offsetTotal: TimeInterval = 0
    private(set) var hitCount = 0
    private(set) var timeline: [TimingPoint] = []
    private(set) var feverCharge = 0
    private(set) var feverEnd: TimeInterval?
    private(set) var fevers = 0
    private(set) var feverPoints = 0
    private(set) var lostPoints = LostPoints()

    init(rules: GameRules = GameRules()) {
        self.rules = rules
        health = rules.startingHealth
        lowestHealth = rules.startingHealth
    }

    func chaseText(best: Int, lead: Int? = nil) -> String? {
        guard best > 0 else {
            return nil
        }
        if score <= best, let lead {
            return "최고 기록보다 \(lead < 0 ? "-" : "+")\(abs(lead).formatted())"
        }
        return score > best ? "신기록 달성 중!" : "최고까지 \((best - score).formatted())"
    }

    var feverProgress: Double {
        Double(feverCharge) / Double(Self.feverTarget)
    }

    var isFeverReady: Bool {
        rules.savesFever && feverCharge >= Self.feverTarget
    }

    func isFever(at time: TimeInterval) -> Bool {
        feverEnd.map { time < $0 } ?? false
    }

    var isInDanger: Bool {
        (1...Self.dangerHealth).contains(health)
    }

    static func lostCombo(from old: Int, to new: Int) -> Int? {
        new < old && old >= notableCombo ? old : nil
    }

    static func milestone(from old: Int, to new: Int) -> Int? {
        let reached = new / milestoneInterval
        return new > old && reached > old / milestoneInterval ? reached * milestoneInterval : nil
    }

    var perfectStreakText: String? {
        perfectStreak >= Self.shownPerfectStreak ? "Perfect \(perfectStreak)번 연속" : nil
    }

    var multiplier: Int {
        min(1 + combo / Self.multiplierStep, Self.maximumMultiplier)
    }

    var nextMultiplier: Int? {
        multiplier < Self.maximumMultiplier ? multiplier + 1 : nil
    }

    var multiplierProgress: Double {
        nextMultiplier == nil ? 1 : Double(combo % Self.multiplierStep) / Double(Self.multiplierStep)
    }

    var accuracy: Double {
        let total = Judgement.allCases.reduce(0) { $0 + count(of: $1) }
        guard total > 0 else {
            return 0
        }
        let earned = Double(count(of: .perfect)) + Double(count(of: .good)) * 0.6
        return earned / Double(total)
    }

    var averageOffset: TimeInterval? {
        hitCount > 0 ? offsetTotal / Double(hitCount) : nil
    }

    static let liveRankMinimum = 10
    static let notableCombo = 20
    static let multiplierStep = 10
    static let maximumMultiplier = 4

    var rank: GameResult.Rank {
        let reached = GameResult.Rank.allCases.first { accuracy >= $0.requiredAccuracy } ?? .c
        return reached == .s && obstacleHits > 0 ? .a : reached
    }

    var liveRank: GameResult.Rank? {
        timeline.count >= Self.liveRankMinimum ? rank : nil
    }

    func accuracy(in lane: Lane) -> Double? {
        let judgements = timeline.filter { $0.lane == lane }.map(\.judgement)
        guard !judgements.isEmpty else {
            return nil
        }
        let earned = judgements.reduce(0.0) { $0 + ($1 == .perfect ? 1 : $1 == .good ? 0.6 : 0) }
        return earned / Double(judgements.count)
    }

    var mistakes: Int {
        count(of: .miss) + obstacleHits + brokenHolds
    }

    var weakLane: (lane: Lane, misses: Int)? {
        let missed = timeline.filter { $0.judgement == .miss }.compactMap(\.lane)
        let counts = Lane.allCases.map { lane in (lane: lane, misses: missed.filter { $0 == lane }.count) }
        guard let worst = counts.max(by: { $0.misses < $1.misses }),
              worst.misses >= 3, worst.misses * 2 > missed.count else {
            return nil
        }
        return worst
    }

    func count(of judgement: Judgement) -> Int {
        counts[judgement, default: 0]
    }

    mutating func record(
        _ judgement: Judgement,
        offset: TimeInterval? = nil,
        at time: TimeInterval = 0,
        in lane: Lane? = nil
    ) {
        lostPoints.record(judgement, multiplier: multiplier)
        counts[judgement, default: 0] += 1
        timeline.append(TimingPoint(time: time, judgement: judgement, offset: offset, lane: lane))
        if let offset {
            offsetTotal += offset
            hitCount += 1
            if judgement == .good {
                earlyCount += offset < 0 ? 1 : 0
                lateCount += offset < 0 ? 0 : 1
            }
        }
        perfectStreak = judgement == .perfect ? perfectStreak + 1 : 0
        bestPerfectStreak = max(bestPerfectStreak, perfectStreak)
        switch judgement {
        case .perfect:
            extendCombo(points: judgement.points, healing: 2, at: time)
            chargeFever(by: 2, at: time)
        case .good:
            extendCombo(points: judgement.points, healing: 1, at: time)
            chargeFever(by: 1, at: time)
        case .miss:
            combo = 0
            health = max(health - 8, 0)
            loseFeverCharge()
        }
    }

    mutating func recordBonusNote() {
        bonusNotes += 1
    }

    mutating func recordHeart() {
        health = min(health + Self.heartHealing, Self.maximumHealth)
    }

    mutating func recordBolt(at time: TimeInterval) {
        if let feverEnd, isFever(at: time) {
            self.feverEnd = feverEnd + Self.boltExtension
        } else {
            chargeFever(by: Self.boltCharge, at: time)
        }
    }

    mutating func recordBlockedObstacle() {
        blockedObstacles += 1
    }

    mutating func recordHold(completed: Bool, at time: TimeInterval = .infinity) {
        if completed {
            completedHolds += 1
            addScore(Self.holdPoints * multiplier, at: time)
        } else {
            brokenHolds += 1
            combo = 0
            perfectStreak = 0
        }
    }

    mutating func recordDodge() {
        dodgedObstacles += 1
    }

    mutating func recordCloseDodge(at time: TimeInterval = .infinity) {
        closeDodges += 1
        addScore(Self.closeDodgePoints, at: time)
    }

    mutating func recordObstacleHit(_ guide: NoteGuide = .wall) {
        obstacleHits += 1
        obstacleHitsByGuide[guide, default: 0] += 1
        combo = 0
        perfectStreak = 0
        health = max(health - rules.obstacleDamage, 0)
        loseFeverCharge()
    }

    private mutating func addScore(_ points: Int, at time: TimeInterval) {
        guard isFever(at: time) else {
            score += points
            return
        }
        score += points * Self.feverBonus
        feverPoints += points * (Self.feverBonus - 1)
    }

    private mutating func chargeFever(by amount: Int, at time: TimeInterval) {
        guard !isFever(at: time) else {
            return
        }
        feverCharge += amount * rules.feverGain
        guard feverCharge >= Self.feverTarget else {
            return
        }
        if rules.savesFever {
            feverCharge = Self.feverTarget
        } else {
            beginFever(at: time)
        }
    }

    mutating func startFever(at time: TimeInterval) -> Bool {
        guard isFeverReady, !isFever(at: time) else {
            return false
        }
        beginFever(at: time)
        return true
    }

    private mutating func beginFever(at time: TimeInterval) {
        feverCharge = 0
        fevers += 1
        feverEnd = time + Self.feverDuration
    }

    private mutating func loseFeverCharge() {
        feverCharge = max(feverCharge - Self.feverTarget / 4, 0)
    }

    private mutating func extendCombo(points: Int, healing: Int, at time: TimeInterval) {
        addScore(points * multiplier, at: time)
        combo += 1
        maxCombo = max(maxCombo, combo)
        health = min(health + healing, Self.maximumHealth)
    }
}

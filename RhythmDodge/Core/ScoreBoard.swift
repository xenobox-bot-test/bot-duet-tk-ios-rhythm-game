import Foundation

struct TimingPoint: Equatable, Sendable {
    let time: TimeInterval
    let judgement: Judgement
    let offset: TimeInterval?
    var lane: Lane?
}

struct ScoreBoard: Equatable, Sendable {
    static let maximumHealth = 100
    static let obstacleDamage = 20
    static let dangerHealth = 30
    static let closeDodgePoints = 500
    static let holdPoints = 1000
    static let milestoneInterval = 50

    private(set) var score = 0
    private(set) var combo = 0
    private(set) var maxCombo = 0
    private(set) var health = ScoreBoard.maximumHealth
    private(set) var obstacleHits = 0
    private(set) var blockedObstacles = 0
    private(set) var closeDodges = 0
    private(set) var completedHolds = 0
    private(set) var brokenHolds = 0
    private(set) var counts: [Judgement: Int] = [:]
    private(set) var earlyCount = 0
    private(set) var lateCount = 0
    private var offsetTotal: TimeInterval = 0
    private(set) var hitCount = 0
    private(set) var timeline: [TimingPoint] = []

    func chaseText(best: Int, lead: Int? = nil) -> String? {
        guard best > 0 else {
            return nil
        }
        if score <= best, let lead {
            return "최고 기록보다 \(lead < 0 ? "-" : "+")\(abs(lead).formatted())"
        }
        return score > best ? "신기록 달성 중!" : "최고까지 \((best - score).formatted())"
    }

    var isInDanger: Bool {
        (1...Self.dangerHealth).contains(health)
    }

    static func milestone(from old: Int, to new: Int) -> Int? {
        let reached = new / milestoneInterval
        return new > old && reached > old / milestoneInterval ? reached * milestoneInterval : nil
    }

    var multiplier: Int {
        min(1 + combo / 10, 4)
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
        switch judgement {
        case .perfect:
            extendCombo(points: 1000, healing: 2)
        case .good:
            extendCombo(points: 600, healing: 1)
        case .miss:
            combo = 0
            health = max(health - 8, 0)
        }
    }

    mutating func recordBlockedObstacle() {
        blockedObstacles += 1
    }

    mutating func recordHold(completed: Bool) {
        if completed {
            completedHolds += 1
            score += Self.holdPoints * multiplier
        } else {
            brokenHolds += 1
            combo = 0
        }
    }

    mutating func recordCloseDodge() {
        closeDodges += 1
        score += Self.closeDodgePoints
    }

    mutating func recordObstacleHit() {
        obstacleHits += 1
        combo = 0
        health = max(health - Self.obstacleDamage, 0)
    }

    private mutating func extendCombo(points: Int, healing: Int) {
        score += points * multiplier
        combo += 1
        maxCombo = max(maxCombo, combo)
        health = min(health + healing, Self.maximumHealth)
    }
}

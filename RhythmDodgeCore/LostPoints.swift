struct LostPoints: Equatable, Sendable {
    enum Cause: CaseIterable, Sendable {
        case combo
        case miss
        case good

        var title: String {
            switch self {
            case .combo: "콤보가 끊겨서"
            case .miss: "놓쳐서"
            case .good: "Good이 나와서"
            }
        }

        var advice: String {
            switch self {
            case .combo: "콤보를 지키면 점수가 가장 많이 올라요"
            case .miss: "놓치는 노트만 줄여도 점수가 가장 많이 올라요"
            case .good: "조금만 더 정확하게 치면 점수가 가장 많이 올라요"
            }
        }
    }

    struct Loss: Identifiable, Equatable, Sendable {
        let cause: Cause
        let points: Int

        var id: Cause { cause }
    }

    private(set) var points: [Cause: Int] = [:]
    private var notes = 0

    mutating func record(_ judgement: Judgement, multiplier: Int) {
        let whole = min(1 + notes / ScoreBoard.multiplierStep, ScoreBoard.maximumMultiplier)
        notes += 1
        switch judgement {
        case .perfect:
            break
        case .good:
            points[.good, default: 0] += (Judgement.perfect.points - Judgement.good.points) * whole
        case .miss:
            points[.miss, default: 0] += Judgement.perfect.points * whole
        }
        points[.combo, default: 0] += judgement.points * max(whole - multiplier, 0)
    }

    var total: Int {
        points.values.reduce(0, +)
    }

    var losses: [Loss] {
        Cause.allCases
            .map { Loss(cause: $0, points: points[$0, default: 0]) }
            .filter { $0.points > 0 }
            .sorted { $0.points > $1.points }
    }

    func share(of cause: Cause) -> Double {
        total > 0 ? Double(points[cause, default: 0]) / Double(total) : 0
    }
}

extension Judgement {
    var points: Int {
        switch self {
        case .perfect: 1000
        case .good: 600
        case .miss: 0
        }
    }
}

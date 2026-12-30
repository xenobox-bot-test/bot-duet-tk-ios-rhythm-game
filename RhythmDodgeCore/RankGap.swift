import Foundation

struct RankGap: Equatable, Sendable {
    let target: GameResult.Rank
    let accuracy: Double

    init?(rank: GameResult.Rank?, bestAccuracy: Double?) {
        guard let target = rank?.next, let bestAccuracy else {
            return nil
        }
        self.target = target
        accuracy = max(target.requiredAccuracy - bestAccuracy, 0)
    }

    var text: String {
        let points = (accuracy * 1000 - 0.0001).rounded(.up) / 10
        guard points > 0 else {
            return "\(target.rawValue) 바로 앞"
        }
        return "\(target.rawValue)까지 \(points.formatted(.number.precision(.fractionLength(1))))%"
    }
}

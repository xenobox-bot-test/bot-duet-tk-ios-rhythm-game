import Foundation

struct FriendTarget: Equatable, Sendable {
    static let longestScore = 8

    let score: Int
    let rival: String?

    init(score: Int, rival: String? = nil) {
        self.score = score
        self.rival = rival
    }

    init?(text: String) {
        let digits = text.compactMap(\.wholeNumberValue).filter { (0...9).contains($0) }
        guard (1...Self.longestScore).contains(digits.count) else {
            return nil
        }
        let score = digits.reduce(0) { $0 * 10 + $1 }
        guard score > 0 else {
            return nil
        }
        self.init(score: score)
    }

    func chaseText(for current: Int, lead: Int? = nil) -> String {
        if let lead, current <= score {
            return "\(rival ?? "친구 그림자")보다 \(lead < 0 ? "-" : "+")\(abs(lead).formatted())"
        }
        if let rival {
            return current > score ? "\(rival)보다 앞섰어요!" : "\(rival)까지 \((score - current).formatted())"
        }
        return current > score ? "친구를 앞섰어요!" : "친구까지 \((score - current).formatted())"
    }

    func resultText(for points: Int) -> String {
        let gap = points - score
        let name = rival ?? "친구"
        if gap == 0 {
            return "\(name)와 점수가 같아요"
        }
        return gap > 0
            ? "\(name)보다 \(gap.formatted())점 높아요!"
            : "\(name)를 이기려면 \((-gap).formatted())점이 더 필요해요"
    }
}

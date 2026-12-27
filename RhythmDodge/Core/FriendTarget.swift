import Foundation

struct FriendTarget: Equatable, Sendable {
    static let longestScore = 8

    let score: Int

    init(score: Int) {
        self.score = score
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
        self.score = score
    }

    func chaseText(for current: Int) -> String {
        current > score ? "친구를 앞섰어요!" : "친구까지 \((score - current).formatted())"
    }

    func resultText(for points: Int) -> String {
        let gap = points - score
        if gap == 0 {
            return "친구와 점수가 같아요"
        }
        return gap > 0
            ? "친구보다 \(gap.formatted())점 높아요!"
            : "친구를 이기려면 \((-gap).formatted())점이 더 필요해요"
    }
}
